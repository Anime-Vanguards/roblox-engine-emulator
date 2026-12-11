#!/usr/bin/env node
// Compares r-engine's NextGen solves with Studio's, solve by solve, and names the first stage where they part.
//
//   node tools/physics/solve-diff.mjs <studio.flog> <r-engine-trace.jsonl> [--frames a-b] [--tol 1e-6] [--all] [--json <file>]
//   node tools/physics/solve-diff.mjs <group/name> --r-engine <exe> [--studio <trace dir>] [--take 0] [--keep <trace.jsonl>]
//
// Without --studio the take comes from the truth cache, where probe-group captures keep their traces (studioTake).
// Studio's side is a take traced by `run.mjs capture <scene> --solver nextgen --solver-trace <dir>` (<dir>/<scene>/<n>.flog,
// with <n>.json beside it). r-engine's side is the JSON-lines trace r-engine writes with R_ENGINE_PHYSICS_SOLVER_TRACE=<file>; with a
// scene name and --r-engine, this tool replays the scene on the take's own frame schedule (takeReplay) to make it.
//
// Both traces log every island solve: dt, bodies, rows, the velocity stage's budgets, per AL (dual) iteration the
// objective terms and the linear solve, the position stage, and the step's end. The two solve sequences are aligned
// (see solveDiff). For each pair the first differing quantity, checked in solve order, names the stage:
//   rate          dt or the velocity-stage budgets (the step rate Studio chose)
//   row set       bodies, constraints or rows by kind (island membership, contact generation, joints)
//   start state   the first iteration's inertial term before: the velocities entering the solve (integration of the
//                 step before, gravity, movers)
//   constraint start  the first iteration's AL term before: Jacobian, right-hand side, penalty or warm start
//   linear solve  the linear solver chosen or its iteration count
//   iteration <d> an AL iteration's objective after the step (penalty update, dual update, bounds)
//   iterations    the count of AL iterations (an early stop)
//   position stage  the position stage's inertial term
//   step end      max speed, correction or displacement after the step (integration and write-back); "step end
//                 (float32 solve)" when r-engine solved the island on its float32 path, which logs no iterations to compare
// and unmatched solves are `missing in r-engine` / `missing in Studio`, each named by its cause when the frames line up
// (missingCause): sleep, wake, or an island split differently. The sleep filters themselves are not replayed here.
//
// --skip-limit-al leaves the AL terms out of the check on every solve with a one-sided joint row (an engaged limit, a rope
// or winch, a spring stop or a rod cone): Studio 0.749 logs such a row's residual in constraint_al at a factor of its own, while the
// solve itself agrees (nextgen-triage/limit-rest-one-load f1: 0.70108 of r-engine's residual after the first Newton step and
// exactly 0 from the second on, with the inertial terms equal to 1e-10; constraint-props/rope-light-carrier-hinged: 0.49 of
// r-engine's AL term). The inertial terms, linear solves, iteration counts, position stage and step end are still compared.
// A winch's AL terms agree (measure-constraints/loaded-winch) but are skipped too. --record refuses it: stages.json keeps
// the full check.
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { zstdDecompressSync } from "node:zlib";

const number = v => (Array.isArray(v) ? Number(v[0]) : Number(v));

// Studio's flog -> [{ frame, solve, island, dt, bodies, constraints, rows, budgets, its: [{ al, inertialBefore,
// inertialAfter, alBefore, alAfter, linearSolver, linearIterations }], position, end }] in solve order.
export function parseStudioTrace(text) {
	const solves = new Map();
	let frame = null;
	const at = (solve, island) => {
		const key = `${solve}:${island}`;
		if (!solves.has(key)) solves.set(key, { frame, solve, island, its: [], budgets: null, position: null, end: null });
		return solves.get(key);
	};
	for (const line of text.split(/\r?\n/)) {
		// "PHX <scene> take <n> attempt <a> [clock <id>] PRE|POST <frame>": captures since 2026-12-07 name the take's clock
		const marker = line.match(/PHX \S+ take \d+ attempt \d+(?: clock \S+)? (PRE|POST) (\d+)/);
		if (marker) { frame = marker[1] === "PRE" ? Number(marker[2]) : frame; continue; }
		const json = line.indexOf("primal_trace {");
		if (json >= 0) {
			const e = JSON.parse(line.slice(json + "primal_trace ".length));
			const s = at(e.solve, e.island);
			if (e.ev === "step") Object.assign(s, { frame: s.frame ?? frame, dt: e.dt, bodies: e.bodies, constraints: e.constraints, rows: e.rows, mass: e.mass });
			else if (e.ev === "stage" && e.stage === "velocity") s.budgets = { al: e.budgets.al, linear: e.budgets.linear };
			else if (e.ev === "newton" && e.stage === "velocity") {
				const it = s.its[e.al] ?? (s.its[e.al] = { al: e.al });
				it.linearSolver = e.linear?.linear_solver;
				it.linearIterations = e.linear?.iterations;
			} else if (e.ev === "step_end") s.end = { maxSpeed: number(e.max_speed), maxCorr: number(e.max_position_correction), maxDisp: number(e.max_displacement) };
			continue;
		}
		const objective = line.match(/PrimalObjective\] plain_al solve=(\d+) island=(\d+) stage=(\w+) dual=(\d+) newton=(\d+) (.*)$/);
		if (objective) {
			const s = at(Number(objective[1]), Number(objective[2]));
			const fields = Object.fromEntries(objective[6].split(" ").map(kv => kv.split("=")));
			if (objective[3] === "position") { s.position = { inertialAfter: Number(fields.inertial_term_after) }; continue; }
			const it = s.its[Number(objective[4])] ?? (s.its[Number(objective[4])] = { al: Number(objective[4]) });
			Object.assign(it, { inertialBefore: Number(fields.inertial_term_before), inertialAfter: Number(fields.inertial_term_after),
				alBefore: Number(fields.constraint_al_before), alAfter: Number(fields.constraint_al_after) });
		}
	}
	return [...solves.values()].filter(s => s.dt != null).sort((a, b) => a.solve - b.solve || a.island - b.island);
}

// r-engine's constraint and row counts from a step's rowList. A row that carries `constraint` was counted by r-engine itself
// (trace.rs's studio_counts): the constraint it counts under, null for a row Studio logs none for. That rule keeps a
// hinge's axial friction row, Prescribed on its first solve, under the hinge's alignment constraint. Older traces are
// counted here: a contact's Normal row is one constraint and one unilateral row besides its linear row (a joint's
// one-sided row is unilateral only with a finite bound, a winch's; a taut rope or an engaged limit is not); each joint row block is one constraint; Prescribed
// rows are left out: r-engine solves Torque and RocketPropulsion as rows of a fixed impulse, Studio applies them outside the
// solve and counts none. A spring's Force rows stay: Studio counts the spring (spring-stop-limits-off: 1 constraint on
// both sides).
// -> { constraints, rows, prescribedRows }.
export const UNCOUNTED_KINDS = new Set(["Prescribed"]);
export function rEngineCounts(rowList) {
	const rows = { linear: 0, angular: 0, unilateral: 0 };
	let constraints = 0, prescribedRows = 0, group = null;
	if (rowList.length > 0 && "constraint" in rowList[0]) {
		const seen = new Set();
		for (const r of rowList) {
			if (r.constraint == null) { prescribedRows++; continue; }
			// A newer trace marks the axis Studio counts a row under (a torsion spring's or angular servo's row is linear).
			if (r.countedAngular ?? r.angular) rows.angular++; else rows.linear++;
			// A newer trace marks the rows Studio counts unilateral (an engaged rod cone among the joint rows).
			if (r.unilateral ?? (r.kind === "Normal" && (!r.joint || r.hi != null))) rows.unilateral++;
			seen.add(r.constraint);
		}
		return { constraints: seen.size, rows, prescribedRows };
	}
	for (const r of rowList) {
		if (UNCOUNTED_KINDS.has(r.kind)) { prescribedRows++; continue; }
		if (r.angular) rows.angular++; else rows.linear++;
		if (r.kind === "Normal" && (!r.joint || r.hi != null)) rows.unilateral++;
		if (r.joint) {
			const key = `${r.owner}/${r.block}`;
			if (group !== key) { constraints++; group = key; }
		} else {
			group = null;
			if (r.kind === "Normal") constraints++;
		}
	}
	return { constraints, rows, prescribedRows };
}

// r-engine's R_ENGINE_PHYSICS_SOLVER_TRACE lines -> the same shape. A step that lists its rows (R_ENGINE_PHYSICS_SOLVER_TRACE_ROWS, which
// the replay sets) is counted by rEngineCounts; one that does not keeps r-engine's own counts, Prescribed rows included.
export function parseREngineTrace(text) {
	const solves = [];
	for (const line of text.split(/\r?\n/)) {
		if (!line.startsWith("{")) continue;
		const t = JSON.parse(line);
		if (t.solver && t.solver !== "nextgen") continue;
		const v = t.stages?.velocity;
		const counted = Array.isArray(t.rowList) ? rEngineCounts(t.rowList) : { constraints: t.constraints, rows: t.rows, prescribedRows: null };
		solves.push({
			frame: t.f, phase: t.phase, solve: t.solve, island: t.island, dt: t.dt, bodies: t.bodies, constraints: counted.constraints, rows: counted.rows,
			prescribedRows: counted.prescribedRows, mass: t.mass,
			budgets: v?.budgets ? { al: v.budgets.al, linear: v.budgets.linear } : null,
			limitRows: Array.isArray(t.rowList) ? t.rowList.filter(r => r.joint && r.kind === "Normal").length : null,
			its: (v?.its ?? []).map(it => ({ al: it.al, inertialBefore: it.obj?.inertial_term_before, inertialAfter: it.obj?.inertial_term_after,
				alBefore: it.obj?.constraint_al_before, alAfter: it.obj?.constraint_al_after, linearSolver: it.newton?.linear_solver, linearIterations: it.newton?.iterations })),
			position: t.stages?.position ? { inertialAfter: t.stages.position.inertial_term_after } : null,
			end: t.end ? { maxSpeed: t.end.maxSpeed, maxCorr: t.end.maxCorr, maxDisp: t.end.maxDisp } : null,
		});
	}
	return solves.sort((a, b) => a.frame - b.frame || a.solve - b.solve || a.island - b.island);
}

// Whether two logged numbers agree: relative tol, with an absolute floor for values near zero (Studio's JSON events
// print float32 precision, its objective lines full doubles).
export function close(a, b, tol = 1e-6) {
	if (a == null || b == null) return a == b;
	if (typeof a === "string" || typeof b === "string") return a === b;
	if (!Number.isFinite(a) || !Number.isFinite(b)) return Object.is(a, b);
	return Math.abs(a - b) <= tol * Math.max(Math.abs(a), Math.abs(b), 1e-3);
}

// The first stage where r-engine's solve leaves Studio's, or null when every logged quantity agrees.
export function compareSolve(studio, rEngine, tol = 1e-6, { skipLimitAl = false } = {}) {
	// (r-engine's trace writes a value that is not finite as null)
	const diff = (stage, what, a, b) => ({ stage, what: b === null && a != null ? `${what} (r-engine's is not finite)` : what, studio: a, rEngine: b });
	if (!close(studio.dt, rEngine.dt, tol)) return diff("rate", "dt", studio.dt, rEngine.dt);
	for (const k of ["al", "linear"]) if (studio.budgets && rEngine.budgets && studio.budgets[k] !== rEngine.budgets[k]) return diff("rate", `velocity budget ${k}`, studio.budgets[k], rEngine.budgets[k]);
	for (const k of ["bodies", "constraints"]) if (studio[k] !== rEngine[k]) return diff("row set", k, studio[k], rEngine[k]);
	for (const k of ["linear", "angular", "unilateral"]) if ((studio.rows?.[k] ?? 0) !== (rEngine.rows?.[k] ?? 0)) return diff("row set", `${k} rows`, studio.rows?.[k], rEngine.rows?.[k]);
	// r-engine solves an island with contact rows only on its float32 path (nextgen/float32.rs), which logs no AL iterations:
	// only the step's end can be compared there.
	const float32 = rEngine.its.length === 0 && studio.its.length > 0;
	// --skip-limit-al: Studio logs a unilateral joint row's AL term at a factor of its own (see the header).
	const skipAl = skipLimitAl && rEngine.limitRows > 0;
	const [s0, r0] = [studio.its[0], rEngine.its[0]];
	if (s0 && r0) {
		// Studio puts a Torque's or RocketPropulsion's impulse in the inertial term, r-engine in Prescribed rows: the objective terms
		// then differ by construction, and the verdict says so.
		const prescribed = rEngine.prescribedRows ? ` (r-engine solves ${rEngine.prescribedRows} Prescribed rows Studio applies as forces)` : "";
		if (!close(s0.inertialBefore, r0.inertialBefore, tol)) return diff("start state", `inertial term before iteration 0${prescribed}`, s0.inertialBefore, r0.inertialBefore);
		if (!skipAl && !close(s0.alBefore, r0.alBefore, tol)) return diff("constraint start", `AL term before iteration 0${prescribed}`, s0.alBefore, r0.alBefore);
	}
	for (let d = 0; d < Math.min(studio.its.length, rEngine.its.length); d++) {
		const [s, r] = [studio.its[d] ?? {}, rEngine.its[d] ?? {}];
		if (s.linearSolver && r.linearSolver && s.linearSolver !== r.linearSolver) return diff("linear solve", `solver at iteration ${d}`, s.linearSolver, r.linearSolver);
		if (s.linearIterations != null && r.linearIterations != null && s.linearIterations !== r.linearIterations) return diff("linear solve", `linear iterations at iteration ${d}`, s.linearIterations, r.linearIterations);
		if (!close(s.inertialAfter, r.inertialAfter, tol)) return diff(`iteration ${d}`, "inertial term after", s.inertialAfter, r.inertialAfter);
		// Both log an iteration's constraint_al_after after its Newton step and before its dual update, with the multipliers
		// the step was taken with (loaded-winch: Studio dual 0 after 0.0472, dual 1 before 0.1415231). The update shows in
		// the next iteration's constraint_al_before.
		if (skipAl) continue;
		if (!close(s.alAfter, r.alAfter, tol)) return diff(`iteration ${d}`, "AL term after the Newton step", s.alAfter, r.alAfter);
		const [sNext, rNext] = [studio.its[d + 1]?.alBefore, rEngine.its[d + 1]?.alBefore];
		if (sNext !== undefined && rNext !== undefined && !close(sNext, rNext, tol)) return diff(`iteration ${d}`, "AL term after the dual update", sNext, rNext);
	}
	if (!float32 && studio.its.length !== rEngine.its.length) return diff("iterations", "AL iterations", studio.its.length, rEngine.its.length);
	if (!float32 && Boolean(studio.position) !== Boolean(rEngine.position)) return diff("position stage", "logged by one side only", Boolean(studio.position), Boolean(rEngine.position));
	if (!float32 && studio.position && rEngine.position && !close(studio.position.inertialAfter, rEngine.position.inertialAfter, tol)) return diff("position stage", "inertial term after", studio.position.inertialAfter, rEngine.position.inertialAfter);
	// r-engine's float32 path logs a wrong maxSpeed at the step end (FLOAT-O fixes the logging; then compare it again)
	for (const k of float32 ? ["maxCorr", "maxDisp"] : ["maxSpeed", "maxCorr", "maxDisp"]) if (studio.end && rEngine.end && !close(studio.end[k], rEngine.end[k], tol)) return { ...diff(float32 ? "step end (float32 solve)" : "step end", k, studio.end[k], rEngine.end[k]), float32 };
	return null;
}


// Solve shape: what a pair must share to be the same solve (dt, bodies, constraints, rows by kind).
export const shape = s => [Number(s.dt).toPrecision(6), s.bodies, s.constraints, s.rows?.linear ?? 0, s.rows?.angular ?? 0, s.rows?.unilateral ?? 0].join(",");

// Edit costs (a gap costs 4): equal shape and outcome (speed after the step, first inertial term) 0; equal shape 1; the
// same dt and bodies with other rows 5; anything else 7. A pair of strangers (7) is cheaper than two gaps (8) but
// dearer than one, so a solve one side lacks shows as a gap rather than shifting every later pair. The scripts are
// built over the reversed sequences, so of equal-cost scripts the one that pairs early solves and leaves gaps late wins:
// the first reported difference is then the earliest real one.
export function alignSolves(a, b, tol = 1e-6) {
	const ra = [...a].reverse(), rb = [...b].reverse();
	const n = ra.length, m = rb.length, ka = ra.map(shape), kb = rb.map(shape);
	const sub = (x, y) => {
		if (ka[x] === kb[y]) return close(ra[x].end?.maxSpeed, rb[y].end?.maxSpeed, tol) && close(ra[x].its[0]?.inertialBefore, rb[y].its[0]?.inertialBefore ?? ra[x].its[0]?.inertialBefore, tol) ? 0 : 1;
		return close(ra[x].dt, rb[y].dt, tol) && ra[x].bodies === rb[y].bodies ? 5 : 7;
	};
	const W = m + 1, cost = new Uint32Array((n + 1) * W);
	for (let i = 0; i <= n; i++) cost[i * W] = 4 * i;
	for (let j = 0; j <= m; j++) cost[j] = 4 * j;
	for (let i = 1; i <= n; i++) for (let j = 1; j <= m; j++)
		cost[i * W + j] = Math.min(cost[(i - 1) * W + j - 1] + sub(i - 1, j - 1), cost[(i - 1) * W + j] + 4, cost[i * W + j - 1] + 4);
	const pairs = [];
	let i = n, j = m;
	while (i > 0 || j > 0) {
		if (i > 0 && j > 0 && cost[i * W + j] === cost[(i - 1) * W + j - 1] + sub(i - 1, j - 1)) { pairs.push([ra[i - 1], rb[j - 1]]); i--; j--; }
		else if (i > 0 && cost[i * W + j] === cost[(i - 1) * W + j] + 4) { pairs.push([ra[i - 1], null]); i--; }
		else { pairs.push([null, rb[j - 1]]); j--; }
	}
	return pairs;
}

// Pairs one frame's solves. Islands come in another order on each side (hinge-pairs2: Studio solves the 3-body island
// first, r-engine eighth), so solves of the same mass (total, min and max, float32 close) pair first, step by step (an
// island's substeps in order): each Studio solve with the same-mass island of r-engine's earliest unpaired step whose logged
// terms are nearest (plane-offset-clock: seven 2-body arms of mass 2, all terms 0 but the position stage's; Studio's
// first island is the gap-1 arm and r-engine's the gap-2 one, so pairing in order put the gap-2 arm's position term, 4x,
// against the gap-1 arm's). The rest go through alignSolves by shape. Pairs come back in Studio's solve order; a solve
// only r-engine has goes right after the Studio solve paired with r-engine's solve before it.
export const sameMass = (a, b) => a.mass != null && b.mass != null && ["total", "min", "max"].every(k => close(a.mass[k], b.mass[k], 1e-5));
const terms = s => [s.its?.[0]?.inertialBefore, s.its?.[0]?.alBefore, s.its?.[0]?.inertialAfter, s.its?.[0]?.alAfter, s.position?.inertialAfter, s.end?.maxSpeed, s.end?.maxCorr];
const termDistance = (a, b) => {
	const y = terms(b);
	return terms(a).reduce((d, x, k) => x == null || y[k] == null || x === y[k] ? d : d + Math.abs(x - y[k]) / Math.max(Math.abs(x), Math.abs(y[k])), 0);
};
// Of a step's equal-mass islands, one with the same rows first (measure-constraints/pivot-startup-threshold: 74 pairs of
// 1-stud parts, each a hinge, ball socket or universal, logged in another order on each side), then by logged terms.
const pairCost = (s, r) => (shape(s) === shape(r) ? 0 : 1e9) + termDistance(s, r);
export function pairFrame(studio, rEngine, tol = 1e-6) {
	const used = new Set(), byMass = new Map();
	for (const [i, s] of studio.entries()) {
		const first = rEngine.findIndex((r, j) => !used.has(j) && sameMass(s, r));
		if (first < 0) continue;
		let j = first;
		for (let k = first + 1; k < rEngine.length; k++) {
			if (!used.has(k) && rEngine[k].solve === rEngine[first].solve && sameMass(s, rEngine[k]) && pairCost(s, rEngine[k]) < pairCost(s, rEngine[j])) j = k;
		}
		used.add(j); byMass.set(i, j);
	}
	const restS = studio.filter((_, i) => !byMass.has(i)), restR = rEngine.filter((_, j) => !used.has(j));
	const pairs = [...[...byMass].map(([i, j]) => [studio[i], rEngine[j]]), ...alignSolves(restS, restR, tol)];
	const si = new Map(studio.map((s, i) => [s, i])), rj = new Map(rEngine.map((r, j) => [r, j]));
	const studioAt = new Map(pairs.filter(([s, r]) => s && r).map(([s, r]) => [rj.get(r), si.get(s)]));
	const key = ([s, r]) => {
		if (s) return si.get(s);
		let at = -1;
		for (const [j, i] of studioAt) if (j < rj.get(r) && i > at) at = i;
		return at + 0.5 + rj.get(r) / (2 * rEngine.length + 2);
	};
	return pairs.sort((x, y) => key(x) - key(y));
}

// Aligns the two traces and compares each pair (compareSolve). When both traces mark frames on the same clock (a
// frame-locked take, or r-engine replayed on the take's own frame schedule by --r-engine), solves are paired frame by frame (pairFrame);
// otherwise, or when fewer than half the shorter trace's frames are shared, the whole sequences are aligned at once (at most 6000 solves a side).
// --frames limits both sides to those frames. Unpaired solves are `missing in r-engine` / `missing in Studio`, with a
// `cause` (missingCause) when the frames line up.
// -> { solves: [studio, r-engine], anchored, matched, differing: [{ frame, studioFrame, studioSolve, rEngineSolve, stage, what,
// cause?, studio, r-engine }], first, byStage }.
export function solveDiff(studioSolves, rEngineSolves, { tol = 1e-6, from = -Infinity, to = Infinity, skipLimitAl = false } = {}) {
	const inside = s => s.frame != null && s.frame >= from && s.frame <= to;
	const studio = studioSolves.filter(inside), rEngine = rEngineSolves.filter(inside);
	const framesOf = list => new Set(list.map(s => s.frame));
	// The traces line up when they share at least half the shorter one's frames.
	const linedUp = (a, b) => {
		const [fa, fb] = [framesOf(a), framesOf(b)];
		return [...fa].filter(f => fb.has(f)).length >= Math.max(1, 0.5 * Math.min(fa.size, fb.size));
	};
	const [fs1, fs2] = [framesOf(studio), framesOf(rEngine)];
	const anchored = linedUp(studio, rEngine);
	let pairs;
	if (anchored) {
		pairs = [];
		for (const frame of [...new Set([...fs1, ...fs2])].sort((x, y) => x - y))
			pairs.push(...pairFrame(studio.filter(s => s.frame === frame), rEngine.filter(s => s.frame === frame), tol));
	} else {
		if (studio.length > 6000 || rEngine.length > 6000) throw new Error(`the traces' frames do not line up and they are too long to align whole (${studio.length} and ${rEngine.length} solves): pass --frames`);
		pairs = alignSolves(studio, rEngine, tol);
	}
	const differing = [];
	let matched = 0;
	// A side's solves that pair with none or with an island of another size: it grouped those bodies differently.
	const regrouped = k => pairs.filter(p => p[k] && p[1 - k]?.bodies !== p[k].bodies).map(p => p[k]);
	// A missing solve's cause reads the whole traces, and needs their frames to line up (not just the window's).
	const regroupedBoth = [regrouped(0), regrouped(1)], whole = [studioSolves, rEngineSolves].map(list => list.filter(s => s.frame != null));
	const named = linedUp(...whole);
	for (const [s, r] of pairs) {
		const at = { frame: (r ?? s).frame, studioFrame: s?.frame ?? null, studioSolve: s ? `${s.solve}:${s.island}` : null, rEngineSolve: r ? `${r.solve}:${r.island}` : null };
		if (!s || !r) {
			const one = s ?? r;
			const k = s ? 0 : 1;
			const why = named ? missingCause(one, { mine: whole[k], other: whole[1 - k], regroupedMine: regroupedBoth[k], regroupedOther: regroupedBoth[1 - k], side: k ? "Studio" : "r-engine" }) : null;
			differing.push({ ...at, stage: s ? "missing in r-engine" : "missing in Studio", what: `dt ${Number(one.dt).toPrecision(4)}, ${one.bodies} bodies, ${one.constraints} constraints${!s && one.prescribedRows ? ` and ${one.prescribedRows} Prescribed rows Studio applies as forces` : ""}${why ? `; ${why.cause}: ${why.detail}` : ""}`, ...(why ? { cause: why.cause } : {}) });
			continue;
		}
		matched++;
		const d = compareSolve(s, r, tol, { skipLimitAl });
		if (d) differing.push({ ...at, ...d });
	}
	const byStage = {};
	for (const d of differing) byStage[d.stage] = (byStage[d.stage] ?? 0) + 1;
	return { solves: [studio.length, rEngine.length], anchored, matched, differing, first: differing[0] ?? null, byStage };
}

// Why a solve (`one`) is on one side only, from both sides' whole traces (not just the --frames window), so the cause
// doesn't change with the window. `mine` is the side with the solve, `other` the side without it; `regroupedMine` and
// `regroupedOther` are each side's solves that pair with none or with an island of another size. Frames are compared
// as they are, so the two traces' frames must line up. In order:
// - "island split": that frame, both sides' regrouped solves hold the same number of bodies in islands of other sizes;
// - "substeps": the other side solves an island of as many bodies that frame, in fewer steps;
// - "sleep": the other side solves fewer islands of as many bodies that frame, or stopped solving one while this side
//   kept solving it;
// - "wake": the other side solves none since both stopped (or never had), and starts later than this side or never.
// Null when the other side never solves an island of that size.
export function missingCause(one, { mine, other, regroupedMine, regroupedOther, side = "the other side" }) {
	const here = list => list.filter(o => o.frame === one.frame);
	const total = list => list.reduce((n, o) => n + o.bodies, 0);
	const splitOther = here(regroupedOther), splitMine = here(regroupedMine);
	if (splitOther.length && total(splitOther) === total(splitMine))
		return { cause: "island split", detail: `${side} solves those ${total(splitMine)} bodies as ${splitOther.map(o => o.bodies).join(" + ")} that frame, not ${splitMine.map(o => o.bodies).join(" + ")}` };
	const n = one.bodies, sameMine = mine.filter(o => o.bodies === n), sameOther = other.filter(o => o.bodies === n);
	const otherHere = here(sameOther), mineHere = here(sameMine);
	if (otherHere.length) {
		const steps = list => new Set(list.map(o => o.solve)).size;
		if (steps(otherHere) < steps(mineHere)) return { cause: "substeps", detail: `${side} solves an island of ${n} bodies in ${steps(otherHere)} steps that frame, not ${steps(mineHere)}` };
		return { cause: "sleep", detail: `${side} solves ${otherHere.length} islands of ${n} bodies that frame, not ${mineHere.length}` };
	}
	let last = -Infinity, next = Infinity;
	for (const o of sameOther) {
		if (o.frame < one.frame && o.frame > last) last = o.frame;
		if (o.frame > one.frame && o.frame < next) next = o.frame;
	}
	if (last === -Infinity && next === Infinity) return null;
	// The first frame of this side's unbroken run of solves up to this one: after a frame where both sides solved none,
	// both slept and this side woke first.
	const frames = new Set(sameMine.map(o => o.frame));
	let start = one.frame;
	while (frames.has(start - 1)) start--;
	if (start > last + 1)
		return { cause: "wake", detail: last === -Infinity ? `${side} first solves an island of ${n} bodies at frame ${next}`
			: next < Infinity ? `${side} wakes an island of ${n} bodies only at frame ${next}` : `${side} does not solve an island of ${n} bodies again after frame ${last}` };
	return { cause: "sleep", detail: next < Infinity ? `${side} solves no island of ${n} bodies from frame ${last + 1} to ${next - 1}` : `${side} last solves an island of ${n} bodies at frame ${last}` };
}

// --record: the scene's first differing stage goes into a stages file (results/stages.json beside CLUSTERS.md), which
// clusters.mjs reads for its Stage column. One entry per scene, the newest run winning. A take whose trace moved its
// physics (traceAgreement: it left every untraced take) from a PH at or before the first difference is kept but marked
// `moved`, and clusters.mjs leaves it out.
export function stageEntry(result, { take = null, agreement = null, rEngine = null, at = new Date().toISOString() } = {}) {
	const first = result.first;
	const left = agreement?.firstDifference?.frame;
	return {
		stage: first?.stage ?? "none", what: first?.what ?? null, frame: first?.frame ?? null, studio: first?.studio ?? null, rEngine: first?.rEngine ?? null,
		byStage: result.byStage, solves: result.solves, matched: result.matched, differing: result.differing.length,
		moved: left != null && first?.frame != null && left <= first.frame, agreement, take, exe: rEngine, at,
	};
}

export function recordStage(file, scene, result, info) {
	const stages = fs.existsSync(file) ? JSON.parse(fs.readFileSync(file, "utf8")) : {};
	stages[scene] = stageEntry(result, info);
	const sorted = Object.fromEntries(Object.keys(stages).sort().map(k => [k, stages[k]]));
	fs.mkdirSync(path.dirname(file), { recursive: true });
	const tmp = `${file}.${process.pid}.tmp`;
	fs.writeFileSync(tmp, JSON.stringify(sorted, null, 1) + "\n");
	fs.renameSync(tmp, file);
}

export function diffText(result, { all = false } = {}) {
	const lines = [];
	const fmt = v => (typeof v === "number" ? String(+v.toPrecision(10)) : String(v));
	const where = d => (d.studioSolve && d.rEngineSolve ? (d.studioFrame === d.frame ? `frame ${d.frame}` : `Studio frame ${d.studioFrame}, r-engine frame ${d.frame}`)
		: d.studioSolve ? `Studio frame ${d.studioFrame}` : `r-engine frame ${d.frame}`);
	const one = d => `${where(d)} (Studio solve ${d.studioSolve ?? "-"}, r-engine solve ${d.rEngineSolve ?? "-"}): ${d.stage}: ${d.what}${"studio" in d ? ` (Studio ${fmt(d.studio)}, rEngine ${fmt(d.rEngine)})` : ""}`;
	lines.push(`${result.solves[0]} Studio solves, ${result.solves[1]} r-engine solves, ${result.matched} paired ${result.anchored ? "frame by frame" : "as whole sequences (the frames do not line up)"}, ${result.differing.length} differ.`);
	lines.push(result.first ? `First difference: ${one(result.first)}` : "No difference: every logged solve quantity agrees.");
	if (result.differing.length) lines.push(`By stage: ${Object.entries(result.byStage).map(([k, v]) => `${k} ${v}`).join(", ")}`);
	if (all) for (const d of result.differing) lines.push("  " + one(d));
	return lines.join("\n");
}

// The r-engine replay of a traced take: the scene on the take's own frame schedule (its cadence, so a take on Studio's own
// clock replays on that clock too), with the birth witness, at the take's world phase (no birth-tick count, as the
// board's world-phase replays), frozen clock for a frame-locked take. -> the spec runPhysicsBatchAsync takes and its phase.
export function takeReplay(s, take) {
	const side = s.context;
	const witness = take.birth?.[side];
	const dt = take.cadence?.[side]?.dt;
	if (!Array.isArray(dt) || !dt.length) throw new Error("the traced take has no frame cadence to replay");
	if (witness?.setupPosts) throw new Error(`the traced take has ${witness.setupPosts} setup frame(s); their schedule is not in the raw take`);
	return {
		spec: { ...s, replayDt: dt.map(Math.fround), setupDt: [], replayFrameClock: take.clock === "frame", witnessHeight: witness?.born?.p?.[1], independentClock: Boolean(witness?.independentClock) },
		worldPhase: take.traceBirth?.worldPhase ?? null,
		observeSteps: Boolean(witness),
	};
}

async function traceREngine(scene, exe, take, keep) {
	const here = path.dirname(fileURLToPath(import.meta.url));
	const imp = f => import(pathToFileURL(path.join(here, f)).href);
	const { scenariosDirect, useSolver } = await imp("scenario.mjs");
	const { runPhysicsBatchAsync } = await imp("run.mjs");
	useSolver("nextgen");
	const [s] = scenariosDirect([scene]);
	if (!s) throw new Error(`no scenario ${scene}`);
	if (s.context !== "server") throw new Error("capture --solver-trace records server scenes only");
	const { spec, worldPhase, observeSteps } = takeReplay(s, take);
	const scratch = fs.mkdtempSync(path.join(os.tmpdir(), "solve-diff-"));
	const saved = { trace: process.env.R_ENGINE_PHYSICS_SOLVER_TRACE, rows: process.env.R_ENGINE_PHYSICS_SOLVER_TRACE_ROWS, rowsFrom: process.env.R_ENGINE_PHYSICS_SOLVER_TRACE_ROWS_FROM, physics: process.env.R_ENGINE_PHYSICS };
	try {
		fs.mkdirSync(path.join(scratch, "empty"), { recursive: true });
		const trace = keep ?? path.join(scratch, "trace.jsonl");
		fs.rmSync(trace, { force: true });
		process.env.R_ENGINE_PHYSICS_SOLVER_TRACE = trace;
		// every step lists its rows, so parseREngineTrace can leave out the Prescribed rows Studio does not count
		process.env.R_ENGINE_PHYSICS_SOLVER_TRACE_ROWS = "1000000000";
		delete process.env.R_ENGINE_PHYSICS_SOLVER_TRACE_ROWS_FROM; // from frame 0, whatever the shell set
		process.env.R_ENGINE_PHYSICS = "1";
		const [run] = await runPhysicsBatchAsync(exe, [spec], scratch, ["--physics", "on"], null, observeSteps, worldPhase);
		if (run.errors.length) throw new Error(run.errors[0]);
		return fs.readFileSync(trace, "utf8");
	} finally {
		for (const [k, name] of [["trace", "R_ENGINE_PHYSICS_SOLVER_TRACE"], ["rows", "R_ENGINE_PHYSICS_SOLVER_TRACE_ROWS"], ["rowsFrom", "R_ENGINE_PHYSICS_SOLVER_TRACE_ROWS_FROM"], ["physics", "R_ENGINE_PHYSICS"]]) if (saved[k] == null) delete process.env[name]; else process.env[name] = saved[k];
		fs.rmSync(scratch, { recursive: true, force: true });
	}
}

// A traced Studio take of a scene: from --studio <dir> (capture --solver-trace's <dir>/<scene>/<n>.flog), or by default
// from the truth cache, where probe-group captures keep theirs (run.mjs keepSolverTraces:
// <cache>/solver-trace/<studio>/<scene>/<key>.flog.zst, default startup profile). --take is the take's number in the
// folder (0 newest) or its key; with `hash`, takes of an older version of the scene are skipped. -> { file, flog, take }.
export async function studioTake(scene, dir, which = 0, hash = null) {
	if (!dir) {
		const here = path.dirname(fileURLToPath(import.meta.url));
		const scenario = await import(pathToFileURL(path.join(here, "scenario.mjs")).href);
		const { cacheDirectory } = await import(pathToFileURL(path.join(here, "truth.mjs")).href);
		scenario.useSolver("nextgen");
		if (!cacheDirectory()) throw new Error("no truth cache: give --studio <dir>");
		// (studio is a live binding: read it after useSolver)
		dir = path.join(cacheDirectory(), "solver-trace", scenario.studio);
	}
	const folder = path.join(dir, scene);
	if (!fs.existsSync(folder)) throw new Error(`no traced take of ${scene} in ${dir}`);
	const read = name => {
		const plain = path.join(folder, name);
		if (fs.existsSync(plain)) return fs.readFileSync(plain, "utf8");
		if (fs.existsSync(plain + ".zst")) return zstdDecompressSync(fs.readFileSync(plain + ".zst")).toString("utf8");
		throw new Error(`missing ${plain}`);
	};
	// Newest first; with the scene's hash, only takes of the scene as it is now.
	const files = fs.readdirSync(folder).filter(n => /\.flog(\.zst)?$/.test(n));
	let keys = [...new Set(files.map(n => n.replace(/\.flog(\.zst)?$/, "")))];
	const time = key => Math.max(...files.filter(n => n.startsWith(key + ".flog")).map(n => fs.statSync(path.join(folder, n)).mtimeMs));
	keys.sort((a, b) => time(b) - time(a) || a.localeCompare(b));
	const takeOf = key => JSON.parse(read(key + ".json"));
	if (hash) {
		const all = keys.length;
		keys = keys.filter(key => takeOf(key).hash === hash);
		if (!keys.length && all) throw new Error(`the ${all} traced take(s) of ${scene} in ${dir} are of an older version of the scene: capture it again`);
	}
	const key = keys.includes(String(which)) ? String(which) : keys[Number(which)];
	if (key == null) throw new Error(`no take ${which} of ${scene} (${keys.length} traced: ${keys.join(", ") || "none"})`);
	return { file: path.join(folder, key + ".flog"), flog: read(key + ".flog"), take: takeOf(key) };
}

async function sceneHash(scene) {
	const here = path.dirname(fileURLToPath(import.meta.url));
	const { scenariosDirect, useSolver } = await import(pathToFileURL(path.join(here, "scenario.mjs")).href);
	useSolver("nextgen");
	const [s] = scenariosDirect([scene]);
	if (!s) throw new Error(`no scenario ${scene}`);
	return s.hash;
}

export function parseArgs(argv) {
	const opts = { tol: 1e-6, take: 0 }, rest = [];
	for (let i = 0; i < argv.length; i++) {
		const a = argv[i];
		if (["--frames", "--tol", "--json", "--studio", "--take", "--r-engine", "--keep", "--record"].includes(a)) {
			if (i + 1 >= argv.length) throw new Error(`${a} needs a value`);
			opts[a.slice(2).replace(/-(\w)/g, (_, c) => c.toUpperCase())] = argv[++i];
		} else if (a === "--all") opts.all = true;
		else if (a === "--skip-limit-al") opts.skipLimitAl = true;
		else if (a === "--help" || a === "-h") opts.help = true;
		else rest.push(a);
	}
	opts.tol = Number(opts.tol);
	if (!(opts.tol >= 0)) throw new Error("--tol takes a number >= 0");
	opts.from = -Infinity;
	opts.to = Infinity;
	if (opts.frames != null) {
		const m = /^(\d*)(?:-(\d*))?$/.exec(opts.frames);
		if (!m || (m[1] === "" && !m[2])) throw new Error("--frames takes a, a-b, a- or -b");
		opts.from = m[1] === "" ? -Infinity : Number(m[1]);
		opts.to = m[2] === undefined ? opts.from : m[2] === "" ? Infinity : Number(m[2]);
	}
	opts.rest = rest;
	return opts;
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
	const usage = "usage: node tools/physics/solve-diff.mjs <studio.flog> <r-engine-trace.jsonl> [--frames a-b] [--tol 1e-6] [--all] [--skip-limit-al] [--json <file>]\n" +
		"       node tools/physics/solve-diff.mjs <group/name> --r-engine <exe> [--studio <trace dir>] [--take 0] [--keep <trace.jsonl>] [--record <stages.json>] [--skip-limit-al]\n" +
		"  --skip-limit-al  leave the AL terms out on solves with an engaged limit, rope or winch, spring stop or rod cone row (Studio logs\n" +
		"                   their residual at a factor of its own); inertial terms, linear solves, position stage and step end still count";
	let opts, studioText, rEngineText, result, found;
	try {
		opts = parseArgs(process.argv.slice(2));
		if (opts.help) { console.log(usage); process.exit(0); }
		if (!opts.rest.length) throw new Error("nothing to compare");
		if (opts.studio || opts.rEngine) {
			const scene = opts.rest[0];
			if (!opts.rEngine) throw new Error("--r-engine <exe> runs the scene for r-engine's side");
			if (!fs.existsSync(opts.rEngine)) throw new Error(`no executable ${opts.rEngine}`);
			found = await studioTake(scene, opts.studio, opts.take, await sceneHash(scene));
			studioText = found.flog;
			console.log(`Studio take: ${found.file}`);
			rEngineText = await traceREngine(scene, path.resolve(opts.rEngine), found.take, opts.keep && path.resolve(opts.keep));
		} else {
			if (opts.rest.length < 2) throw new Error("give a Studio .flog and an r-engine trace");
			studioText = fs.readFileSync(opts.rest[0], "utf8");
			rEngineText = fs.readFileSync(opts.rest[1], "utf8");
		}
		result = solveDiff(parseStudioTrace(studioText), parseREngineTrace(rEngineText), { tol: opts.tol, from: opts.from, to: opts.to, skipLimitAl: opts.skipLimitAl });
		if (opts.record && opts.skipLimitAl) throw new Error("--record keeps the full check: drop --skip-limit-al");
		if (opts.record) {
			if (!found) throw new Error("--record needs a scene: <group/name> --r-engine <exe>");
			recordStage(path.resolve(opts.record), opts.rest[0], result, { take: found.file, agreement: found.take.traceAgreement ?? null, rEngine: path.resolve(opts.rEngine) });
		}
	} catch (error) {
		console.error(`solve-diff: ${error.message}\n${usage}`);
		process.exit(2);
	}
	console.log(diffText(result, opts));
	if (opts.json) fs.writeFileSync(opts.json, JSON.stringify(result, null, 1));
	process.exit(result.first ? 1 : 0);
}
