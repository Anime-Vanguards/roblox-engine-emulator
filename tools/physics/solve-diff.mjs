#!/usr/bin/env node
// Compares ree's NextGen solves with Studio's, solve by solve, and names the first stage where they part.
//
//   node tools/physics/solve-diff.mjs <studio.flog> <ree-trace.jsonl> [--frames a-b] [--tol 1e-6] [--all] [--json <file>]
//   node tools/physics/solve-diff.mjs <group/name> --studio <trace dir> [--take 0] --ree <exe> [--keep <trace.jsonl>]
//
// Studio's side is a take traced by `run.mjs capture <scene> --solver nextgen --solver-trace <dir>` (<dir>/<scene>/<n>.flog,
// with <n>.json beside it). ree's side is the JSON-lines trace ree writes with REE_PHYSICS_SOLVER_TRACE=<file>; with a
// scene name and --ree, this tool runs the scene once at the take's world phase and birth ticks to make it.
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
//                 (float32 solve)" when ree solved the island on its float32 path, which logs no iterations to compare
// and unmatched solves are `missing in ree` / `missing in Studio` (sleep, wake, or an island split differently).
// Sleep filters themselves are not modelled here (CORE-O's domreplay.mjs replays them for one scene).
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { execFileSync } from "node:child_process";
import { fileURLToPath, pathToFileURL } from "node:url";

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
		const marker = line.match(/PHX \S+ take \d+ attempt \d+ (PRE|POST) (\d+)/);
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

// ree's REE_PHYSICS_SOLVER_TRACE lines -> the same shape.
export function parseReeTrace(text) {
	const solves = [];
	for (const line of text.split(/\r?\n/)) {
		if (!line.startsWith("{")) continue;
		const t = JSON.parse(line);
		if (t.solver && t.solver !== "nextgen") continue;
		const v = t.stages?.velocity;
		solves.push({
			frame: t.f, phase: t.phase, solve: t.solve, island: t.island, dt: t.dt, bodies: t.bodies, constraints: t.constraints, rows: t.rows, mass: t.mass,
			budgets: v?.budgets ? { al: v.budgets.al, linear: v.budgets.linear } : null,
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

// The first stage where ree's solve leaves Studio's, or null when every logged quantity agrees.
export function compareSolve(studio, ree, tol = 1e-6) {
	const diff = (stage, what, a, b) => ({ stage, what, studio: a, ree: b });
	if (!close(studio.dt, ree.dt, tol)) return diff("rate", "dt", studio.dt, ree.dt);
	for (const k of ["al", "linear"]) if (studio.budgets && ree.budgets && studio.budgets[k] !== ree.budgets[k]) return diff("rate", `velocity budget ${k}`, studio.budgets[k], ree.budgets[k]);
	for (const k of ["bodies", "constraints"]) if (studio[k] !== ree[k]) return diff("row set", k, studio[k], ree[k]);
	for (const k of ["linear", "angular", "unilateral"]) if ((studio.rows?.[k] ?? 0) !== (ree.rows?.[k] ?? 0)) return diff("row set", `${k} rows`, studio.rows?.[k], ree.rows?.[k]);
	// ree solves an island with contact rows only on its float32 path (nextgen/float32.rs), which logs no AL iterations:
	// only the step's end can be compared there.
	const float32 = ree.its.length === 0 && studio.its.length > 0;
	const [s0, r0] = [studio.its[0], ree.its[0]];
	if (s0 && r0) {
		if (!close(s0.inertialBefore, r0.inertialBefore, tol)) return diff("start state", "inertial term before iteration 0", s0.inertialBefore, r0.inertialBefore);
		if (!close(s0.alBefore, r0.alBefore, tol)) return diff("constraint start", "AL term before iteration 0", s0.alBefore, r0.alBefore);
	}
	for (let d = 0; d < Math.min(studio.its.length, ree.its.length); d++) {
		const [s, r] = [studio.its[d] ?? {}, ree.its[d] ?? {}];
		if (s.linearSolver && r.linearSolver && s.linearSolver !== r.linearSolver) return diff("linear solve", `solver at iteration ${d}`, s.linearSolver, r.linearSolver);
		if (s.linearIterations != null && r.linearIterations != null && s.linearIterations !== r.linearIterations) return diff("linear solve", `linear iterations at iteration ${d}`, s.linearIterations, r.linearIterations);
		if (!close(s.inertialAfter, r.inertialAfter, tol)) return diff(`iteration ${d}`, "inertial term after", s.inertialAfter, r.inertialAfter);
		if (!close(s.alAfter, r.alAfter, tol)) return diff(`iteration ${d}`, "AL term after", s.alAfter, r.alAfter);
	}
	if (!float32 && studio.its.length !== ree.its.length) return diff("iterations", "AL iterations", studio.its.length, ree.its.length);
	if (!float32 && studio.position && ree.position && !close(studio.position.inertialAfter, ree.position.inertialAfter, tol)) return diff("position stage", "inertial term after", studio.position.inertialAfter, ree.position.inertialAfter);
	for (const k of ["maxSpeed", "maxCorr", "maxDisp"]) if (studio.end && ree.end && !close(studio.end[k], ree.end[k], tol)) return { ...diff(float32 ? "step end (float32 solve)" : "step end", k, studio.end[k], ree.end[k]), float32 };
	return null;
}

// Aligns the two solve sequences and compares the pairs. A traced Studio take runs on Studio's own clock, so its frames
// hold other solves than ree's frame-locked ones; the sequences are aligned instead, as an edit script over each solve's
// shape (dt, bodies, constraints, rows) and outcome (alignSolves): equal shapes pair, a changed shape pairs as a substitution
// (a rate or row-set difference), and an inserted or dropped solve is `missing in ree` / `missing in Studio`. --frames limits both sides
// by ree's frame; Studio's solves are taken from its first frame on, up to as many as ree's window plus a margin.
// -> { solves: [studio, ree], matched, differing: [{ frame, studioSolve, reeSolve, stage, what, studio, ree }], first, byStage }.
export const shape = s => [Number(s.dt).toPrecision(6), s.bodies, s.constraints, s.rows?.linear ?? 0, s.rows?.angular ?? 0, s.rows?.unilateral ?? 0].join(",");

// Edit costs: a pair of equal shape whose speed after the step and first inertial term agree 0, equal shape otherwise 1,
// another shape 2, a gap 2. The content term picks the right partner among a run of same-shaped solves.
export function alignSolves(a, b, tol = 1e-6) {
	const n = a.length, m = b.length, ka = a.map(shape), kb = b.map(shape);
	const sub = (x, y) => (ka[x] !== kb[y] ? 2 : close(a[x].end?.maxSpeed, b[y].end?.maxSpeed, tol) && close(a[x].its[0]?.inertialBefore, b[y].its[0]?.inertialBefore ?? a[x].its[0]?.inertialBefore, tol) ? 0 : 1);
	const cost = new Uint32Array((n + 1) * (m + 1)), W = m + 1;
	for (let i = 0; i <= n; i++) cost[i * W] = 2 * i;
	for (let j = 0; j <= m; j++) cost[j] = 2 * j;
	for (let i = 1; i <= n; i++) for (let j = 1; j <= m; j++)
		cost[i * W + j] = Math.min(cost[(i - 1) * W + j - 1] + sub(i - 1, j - 1), cost[(i - 1) * W + j] + 2, cost[i * W + j - 1] + 2);
	const pairs = [];
	let i = n, j = m;
	while (i > 0 || j > 0) {
		if (i > 0 && j > 0 && cost[i * W + j] === cost[(i - 1) * W + j - 1] + sub(i - 1, j - 1)) { pairs.push([a[i - 1], b[j - 1]]); i--; j--; }
		else if (i > 0 && cost[i * W + j] === cost[(i - 1) * W + j] + 2) { pairs.push([a[i - 1], null]); i--; }
		else { pairs.push([null, b[j - 1]]); j--; }
	}
	return pairs.reverse();
}

export function solveDiff(studioSolves, reeSolves, { tol = 1e-6, from = -Infinity, to = Infinity } = {}) {
	const ree = reeSolves.filter(s => s.frame >= from && s.frame <= to);
	let studio = studioSolves;
	if (Number.isFinite(from) || Number.isFinite(to)) {
		const start = studioSolves.findIndex(s => s.frame >= from);
		studio = start < 0 ? [] : studioSolves.slice(start, start + Math.ceil(ree.length * 1.5) + 8);
	}
	const differing = [];
	let matched = 0, lastFrame = ree[0]?.frame ?? null;
	for (const [s, r] of alignSolves(studio, ree, tol)) {
		if (r) lastFrame = r.frame;
		const at = { frame: lastFrame, studioFrame: s?.frame ?? null, studioSolve: s ? `${s.solve}:${s.island}` : null, reeSolve: r ? `${r.solve}:${r.island}` : null };
		if (!s || !r) {
			const one = s ?? r;
			differing.push({ ...at, stage: s ? "missing in ree" : "missing in Studio", what: `dt ${Number(one.dt).toPrecision(4)}, ${one.bodies} bodies, ${one.constraints} constraints` });
			continue;
		}
		matched++;
		const d = compareSolve(s, r, tol);
		if (d) differing.push({ ...at, ...d });
	}
	const byStage = {};
	for (const d of differing) byStage[d.stage] = (byStage[d.stage] ?? 0) + 1;
	return { solves: [studio.length, ree.length], matched, differing, first: differing[0] ?? null, byStage };
}

export function diffText(result, { all = false } = {}) {
	const lines = [];
	const fmt = v => (typeof v === "number" ? String(+v.toPrecision(10)) : String(v));
	const one = d => `ree frame ${d.frame} (Studio solve ${d.studioSolve ?? "-"}, ree solve ${d.reeSolve ?? "-"}): ${d.stage}: ${d.what}${"studio" in d ? ` (Studio ${fmt(d.studio)}, ree ${fmt(d.ree)})` : ""}`;
	lines.push(`${result.solves[0]} Studio solves, ${result.solves[1]} ree solves, ${result.matched} paired, ${result.differing.length} differ.`);
	lines.push(result.first ? `First difference: ${one(result.first)}` : "No difference: every logged solve quantity agrees.");
	if (result.differing.length) lines.push(`By stage: ${Object.entries(result.byStage).map(([k, v]) => `${k} ${v}`).join(", ")}`);
	if (all) for (const d of result.differing) lines.push("  " + one(d));
	return lines.join("\n");
}

// Runs one scene on ree with the solver trace on, at the traced take's world phase and birth ticks.
async function traceRee(scene, exe, take, keep) {
	const here = path.dirname(fileURLToPath(import.meta.url));
	const { scenariosDirect, reeRun, useSolver } = await import(pathToFileURL(path.join(here, "scenario.mjs")).href);
	useSolver("nextgen");
	const [s] = scenariosDirect([scene]);
	if (!s) throw new Error(`no scenario ${scene}`);
	const scratch = fs.mkdtempSync(path.join(os.tmpdir(), "solve-diff-"));
	try {
		fs.mkdirSync(path.join(scratch, "empty"), { recursive: true });
		const birth = take.traceBirth ?? {};
		const run = reeRun(s, scratch, ["--physics", "on"], 1, false, Boolean(take.birth));
		fs.writeFileSync(run.harness, run.text);
		const trace = keep ?? path.join(scratch, "trace.jsonl");
		fs.rmSync(trace, { force: true });
		const env = { ...process.env, REE_PHYSICS: "1", REE_PHYSICS_SOLVER: "nextgen", REE_PHYSICS_SOLVER_TRACE: trace, REE_PHYSICS_WORLD_PHASE: String(birth.worldPhase ?? 0) };
		if (Number.isFinite(birth.ticks)) env.REE_PHYSICS_BIRTH_TICKS = String(birth.ticks); else delete env.REE_PHYSICS_BIRTH_TICKS;
		execFileSync(exe, ["run", "--harness", run.harness, ...run.args], { env, encoding: "utf8", maxBuffer: 1 << 28, stdio: ["ignore", "pipe", "pipe"] });
		return fs.readFileSync(trace, "utf8");
	} finally {
		fs.rmSync(scratch, { recursive: true, force: true });
	}
}

function parseArgs(argv) {
	const opts = { tol: 1e-6, take: 0 }, rest = [];
	for (let i = 0; i < argv.length; i++) {
		const a = argv[i];
		if (["--frames", "--tol", "--json", "--studio", "--take", "--ree", "--keep"].includes(a)) opts[a.slice(2)] = argv[++i];
		else if (a === "--all") opts.all = true;
		else if (a === "--help" || a === "-h") opts.help = true;
		else rest.push(a);
	}
	opts.tol = Number(opts.tol);
	opts.rest = rest;
	return opts;
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
	const opts = parseArgs(process.argv.slice(2));
	const usage = "usage: node tools/physics/solve-diff.mjs <studio.flog> <ree-trace.jsonl> [--frames a-b] [--tol 1e-6] [--all] [--json <file>]\n" +
		"       node tools/physics/solve-diff.mjs <group/name> --studio <trace dir> [--take 0] --ree <exe> [--keep <trace.jsonl>]";
	if (opts.help || !opts.rest.length) { console.log(usage); process.exit(opts.help ? 0 : 2); }
	let studioText, reeText;
	if (opts.studio) {
		const scene = opts.rest[0], base = path.join(opts.studio, scene, String(opts.take));
		studioText = fs.readFileSync(base + ".flog", "utf8");
		if (!opts.ree) { console.error("--ree <exe> runs the scene for ree's side"); process.exit(2); }
		const take = fs.existsSync(base + ".json") ? JSON.parse(fs.readFileSync(base + ".json", "utf8")) : {};
		reeText = await traceRee(scene, path.resolve(opts.ree), take, opts.keep && path.resolve(opts.keep));
	} else {
		if (opts.rest.length < 2) { console.log(usage); process.exit(2); }
		studioText = fs.readFileSync(opts.rest[0], "utf8");
		reeText = fs.readFileSync(opts.rest[1], "utf8");
	}
	const [from, to] = opts.frames ? opts.frames.split("-").map(Number) : [-Infinity, Infinity];
	const result = solveDiff(parseStudioTrace(studioText), parseReeTrace(reeText), { tol: opts.tol, from, to: to ?? from });
	console.log(diffText(result, opts));
	if (opts.json) fs.writeFileSync(opts.json, JSON.stringify(result, null, 1));
	process.exit(result.first ? 1 : 0);
}
