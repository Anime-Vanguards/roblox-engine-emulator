#!/usr/bin/env node
// The review checklist of a physics change as one command with one verdict. Advisory: the merge train's gates are not
// changed by it and stay fail-closed, and the agent still signs the why file.
//
//   node tools/physics/land-check.mjs --base <main board> --candidate <board> [--off <board>]
//     [--clusters <clusters.json> --cluster <id>[,<id>...]] [--base-exe <exe> --candidate-exe <exe>] [--json <file>]
//
// Boards are board folders (their nextgen/ board is read when present) or scoreboard.json files, all from one scorer.
//   1. kill switch: --off is the candidate exe scored with its kill switch off. Every row must be byte-identical to the
//      base board's (JSON of each row), and no row may be missing on either side.
//   2. lost rows: no exact or within-spread base row may be lost: scored worse (regressions.mjs "lost match") or missing
//      from the candidate board.
//   3. regressions: regressions.mjs's count, by kind, and the distinct rows.
//   4. cluster: the named clusters' rows (from clusters.mjs --json on the base board) before and after: closed, departing
//      later, unchanged, departing earlier, lost (missing or an error on the candidate).
//   5. chaos certificates, one per riser row (a row with a regression other than a lost match), when both exes are
//      given. Each exe replays the scene exactly as the board does (run.mjs sceneReplays: Pass 1 and every birth-phase
//      cohort with its schedule, witness and frame clock). For each cohort the base board assessed, the certificate finds
//      the frame where the two arms part and gives each arm's distance to the cohort's nearest Studio take there and
//      the ratio. A riser is certified only where the arms part at or after the frame the base row already left Studio
//      in that cohort: the change then moved a run that was off Studio already. Printed for the why file.
// Verdict: PASS (kill switch checked and identical, nothing lost, no regression), REVIEW (risers only, each certified;
// or nothing found but the kill switch was not checked), FAIL (anything else). Exit 0, 3 and 1; 2 when the boards
// cannot be read or compared.
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { regressions } from "./regressions.mjs";
import { readBoard } from "./clusters.mjs";
import { fixtureKey } from "./board-index.mjs";

const good = status => status === "exact" || status === "within-spread";
const key = row => `${row.name}|${row.context}`;

// 1. Rows of the kill-switch-off board that are not byte-identical to the base board's (or exist on one side only).
// The expected-file hash is compared with line endings normalised (fixtureKey): main's board may come from a CRLF
// checkout and the lane's from an LF one.
const sameBytes = r => { const { fixtureLF, ...row } = r; return JSON.stringify(row.fixture === undefined ? row : { ...row, fixture: fixtureKey(r) }); };
export function killSwitchDiff(baseRows, offRows) {
	const base = new Map(baseRows.map(r => [key(r), sameBytes(r)]));
	const off = new Map(offRows.map(r => [key(r), sameBytes(r)]));
	const differing = [];
	for (const k of new Set([...base.keys(), ...off.keys()])) if (base.get(k) !== off.get(k)) differing.push(k.split("|")[0]);
	return differing;
}

// 2. Exact or within-spread base rows the candidate board does not have at all.
export function missingGoodRows(baseRows, candidateRows) {
	const cand = new Set(candidateRows.map(key));
	return baseRows.filter(r => good(r.status) && !cand.has(key(r))).map(r => ({ name: r.name, kind: "lost match", base: r.status, candidate: "missing" }));
}

// 4. Where each cluster row went: closed (exact or within spread), later (first departure later), same, earlier, lost
// (missing from the candidate board, or an error there).
export function clusterMove(names, baseRows, candidateRows) {
	const base = new Map(baseRows.map(r => [r.name, r])), cand = new Map(candidateRows.map(r => [r.name, r]));
	const moved = { closed: [], later: [], same: [], earlier: [], lost: [] };
	for (const name of names) {
		const b = base.get(name), c = cand.get(name);
		if (!c || c.status === "error") { moved.lost.push(name); continue; }
		if (good(c.status)) { moved.closed.push(name); continue; }
		const [fb, fc] = [b?.first?.frame, c.first?.frame];
		if (Number.isInteger(fb) && Number.isInteger(fc) && fc !== fb) (fc > fb ? moved.later : moved.earlier).push(name);
		else moved.same.push(name);
	}
	return moved;
}

const distinct = list => [...new Set(list.map(r => r.name))];

export function verdictOf({ offDiffering, found, certificates }) {
	const reasons = [];
	if (offDiffering && offDiffering.length) reasons.push(`kill switch off changes ${offDiffering.length} row(s)`);
	const lost = distinct(found.filter(r => r.kind === "lost match"));
	if (lost.length) reasons.push(`${lost.length} exact or within-spread row(s) lost`);
	const risers = distinct(found.filter(r => r.kind !== "lost match"));
	if (reasons.length) return { verdict: "FAIL", reasons };
	const unchecked = offDiffering ? [] : ["kill switch not checked (give --off <board>)"];
	if (!risers.length) return unchecked.length ? { verdict: "REVIEW", reasons: unchecked } : { verdict: "PASS", reasons: [] };
	const uncertified = risers.filter(name => !certificates?.get(name)?.certified);
	if (uncertified.length) return { verdict: "FAIL", reasons: [`${uncertified.length} of ${risers.length} riser row(s) without a chaos certificate`] };
	return { verdict: "REVIEW", reasons: [`${risers.length} riser row(s), each certified as already off Studio where the arms part: sign the why file`, ...unchecked] };
}

// The base row's birth-phase group that matches a cohort (same world phase, ticks, schedule and takes), or null.
function boardGroup(row, side, cohort) {
	const groups = row?.sides?.[side]?.birthPhase?.groups ?? [];
	const takes = JSON.stringify(cohort.indices.map(i => i + 1));
	return groups.find(g => (g.worldPhase ?? null) === (cohort.worldPhase ?? null) && (g.ticks ?? null) === (cohort.ticks ?? null)
		&& (g.scheduleKey ?? null) === (cohort.scheduleKey ?? null) && JSON.stringify(g.takes) === takes) ?? null;
}

// Each arm's largest body-position distance to the nearest of `takes` at `frame` (Infinity when nothing compares).
export function distanceToStudio(trace, takes, frame) {
	let best = Infinity;
	for (const take of takes) {
		let worst = null;
		for (const [label, item] of take.items) {
			if (item.kind !== "f") continue;
			const t = item.rows.get(frame), r = trace.items.get(label)?.rows.get(frame);
			if (!Array.isArray(t) || !Array.isArray(r)) continue;
			worst = Math.max(worst ?? 0, Math.hypot(r[0] - t[0], r[1] - t[1], r[2] - t[2]));
		}
		if (worst != null) best = Math.min(best, worst);
	}
	return best;
}

// 5. One riser row's chaos certificate. Needs the scene's truth and both exes.
export async function chaosCertificate(baseRow, baseExe, candidateExe) {
	const here = path.dirname(fileURLToPath(import.meta.url));
	const imp = f => import(pathToFileURL(path.join(here, f)).href);
	const { useSolver } = await imp("scenario.mjs");
	const truthMod = await imp("truth.mjs"), { parseTrace } = await imp("trace.mjs"), { firstBitDifference } = await imp("precision.mjs");
	const { sceneReplays } = await imp("run.mjs");
	useSolver("nextgen");
	truthMod.useExpected("nextgen");
	if (baseRow.context === "loopback") return { name: baseRow.name, certified: false, note: "loopback scene: remote views are scored by band, not certified here" };
	const scratch = fs.mkdtempSync(path.join(os.tmpdir(), "land-check-"));
	try {
		const [a, b] = [await sceneReplays(baseExe, baseRow.name, path.join(scratch, "base")), await sceneReplays(candidateExe, baseRow.name, path.join(scratch, "candidate"))];
		const s = a.s;
		const parse = run => {
			if (run.errors.length) throw new Error(run.errors[0]);
			return parseTrace(run.chunks, s.frames, 1, null);
		};
		// The units the board scored: each assessed birth-phase cohort; a side with none (no witness, or no cohort the
		// board could confirm) is scored from Pass 1 against every take.
		const units = [];
		for (const side of new Set(a.cohorts.map(c => c.side))) {
			const assessed = a.cohorts.map((arm, i) => ({ arm, other: b.cohorts[i], group: arm.cohort ? boardGroup(baseRow, side, arm.cohort) : null }))
				.filter(u => u.arm.side === side && u.arm.cohort && u.group?.result);
			if (assessed.length) for (const u of assessed) units.push({ side, cohort: u.arm.cohort, runs: [u.arm.run, u.other.run], baseFirst: u.group.result.first?.frame ?? null });
			else units.push({ side, cohort: null, runs: [a.pass1, b.pass1], baseFirst: baseRow.sides?.[side]?.first?.frame ?? baseRow.first?.frame ?? null });
		}
		let best = null;
		for (const { side, cohort, runs, baseFirst } of units) {
			const [ta, tb] = runs.map(parse);
			const part = firstBitDifference(tb, ta, s.frames);
			if (!part) continue;
			const arm = { cohort };
			const takes = (arm.cohort ? arm.cohort.indices : a.entry.decodedBySide[side].map((_, k) => k)).map(k => a.entry.decodedBySide[side][k]).filter(Boolean);
			const [db, dc] = [distanceToStudio(ta, takes, part.frame), distanceToStudio(tb, takes, part.frame)];
			const certified = Number.isInteger(baseFirst) && part.frame >= baseFirst && Number.isFinite(db) && Number.isFinite(dc);
			const found = { name: baseRow.name, parted: true, side, worldPhase: arm.cohort?.worldPhase ?? null, frame: part.frame, body: part.label, field: part.field,
				baseFirst, baseDistance: db, candidateDistance: dc, ratio: db > 0 && Number.isFinite(dc) ? dc / db : null, certified };
			// The earliest parting decides: a cohort that parts while the base is still on Studio is not chaos.
			if (!best || found.frame < best.frame || (found.frame === best.frame && !found.certified)) best = found;
		}
		return best ?? { name: baseRow.name, parted: false, certified: false, note: "the arms do not part in any cohort the base board assessed: another change moved this row" };
	} finally {
		fs.rmSync(scratch, { recursive: true, force: true });
	}
}

const fmt = v => (typeof v === "number" ? (v === 0 ? "0" : !Number.isFinite(v) ? String(v) : Math.abs(v) < 1e-3 || Math.abs(v) >= 1e4 ? v.toExponential(3) : String(+v.toPrecision(4))) : String(v));

export function landCheckText(report) {
	const lines = [`LAND-CHECK: ${report.verdict}${report.reasons.length ? ` (${report.reasons.join("; ")})` : ""}`];
	lines.push(report.off == null ? "1. kill switch off: not checked (give --off <board>)"
		: `1. kill switch off: ${report.off.length ? `${report.off.length} row(s) differ from the base: ${report.off.slice(0, 5).join(", ")}` : "identical to the base board, row for row"}`);
	const lost = report.found.filter(r => r.kind === "lost match");
	lines.push(`2. exact or within-spread rows lost: ${distinct(lost).length}${lost.length ? ` (${lost.slice(0, 5).map(r => `${r.name}${r.candidate === "missing" ? " missing" : ""}`).join(", ")})` : ""}`);
	const kinds = {};
	for (const r of report.found) kinds[r.kind] = (kinds[r.kind] ?? 0) + 1;
	lines.push(`3. regressions: ${report.found.length} in ${distinct(report.found).length} row(s)${report.found.length ? ` (${Object.entries(kinds).map(([k, n]) => `${k} ${n}`).join(", ")})` : ""}; not comparable: ${report.notComparable}`);
	lines.push(`   board: exact or within spread ${report.good[0]} -> ${report.good[1]}`);
	if (report.cluster) {
		const m = report.cluster.moved;
		lines.push(`4. cluster ${report.cluster.ids.join(",")} (${report.cluster.rows} rows): closed ${m.closed.length}, departing later ${m.later.length}, unchanged ${m.same.length}, departing earlier ${m.earlier.length}, lost ${m.lost.length}`);
	} else lines.push("4. cluster: not given (--clusters <clusters.json> --cluster <id>)");
	if (report.certificates?.length) {
		lines.push("5. chaos certificates (for the why file):");
		for (const c of report.certificates) lines.push(c.error ? `   ${c.name}: not certified (${c.error})` : !c.parted ? `   ${c.name}: not certified: ${c.note}`
			: `   ${c.name}: ${c.certified ? "certified" : "NOT certified"}: arms part at frame ${c.frame} (${c.side}, world phase ${c.worldPhase ?? "-"}, ${c.body} ${c.field}); ` +
				`the base left Studio at frame ${c.baseFirst ?? "-"}; distance to Studio at the parting: base ${fmt(c.baseDistance)}, candidate ${fmt(c.candidateDistance)}, ratio ${c.ratio == null ? "-" : fmt(c.ratio)}`);
	} else if (report.found.some(r => r.kind !== "lost match")) lines.push("5. chaos certificates: not made (give --base-exe and --candidate-exe)");
	return lines.join("\n");
}

function parseArgs(argv) {
	const opts = {};
	for (let i = 0; i < argv.length; i++) {
		const a = argv[i];
		if (["--base", "--candidate", "--off", "--clusters", "--cluster", "--base-exe", "--candidate-exe", "--json"].includes(a)) {
			if (i + 1 >= argv.length) throw new Error(`${a} needs a value`);
			opts[a.slice(2)] = argv[++i];
		} else if (a === "--help" || a === "-h") opts.help = true;
		else throw new Error(`unknown argument ${a}`);
	}
	if (Boolean(opts.clusters) !== Boolean(opts.cluster)) throw new Error("--clusters and --cluster go together");
	if (Boolean(opts["base-exe"]) !== Boolean(opts["candidate-exe"])) throw new Error("--base-exe and --candidate-exe go together");
	return opts;
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
	const usage = "usage: node tools/physics/land-check.mjs --base <main board> --candidate <board> [--off <board>] [--clusters <clusters.json> --cluster <id>[,<id>]] [--base-exe <exe> --candidate-exe <exe>] [--json <file>]";
	let opts, base, candidate, offRows = null, clusterFile = null;
	try {
		opts = parseArgs(process.argv.slice(2));
		if (opts.help) { console.log(usage); process.exit(0); }
		if (!opts.base || !opts.candidate) throw new Error("--base and --candidate are required");
		base = readBoard(opts.base).board;
		candidate = readBoard(opts.candidate).board;
		if ((base.solver ?? "legacy") !== (candidate.solver ?? "legacy") || base.studio !== candidate.studio || (base.scoreVersion ?? 1) !== (candidate.scoreVersion ?? 1))
			throw new Error("the boards must use the same solver, Studio pin and score version");
		if (opts.off) offRows = readBoard(opts.off).board.rows;
		if (opts.clusters) clusterFile = JSON.parse(fs.readFileSync(opts.clusters, "utf8"));
		for (const exe of [opts["base-exe"], opts["candidate-exe"]]) if (exe && !fs.existsSync(exe)) throw new Error(`no executable ${exe}`);
	} catch (error) {
		console.error(`land-check: ${error.message}\n${usage}`);
		process.exit(2);
	}
	const off = offRows ? killSwitchDiff(base.rows, offRows) : null;
	const found = regressions(candidate.rows, base.rows);
	const notComparable = found.notComparable;
	found.push(...missingGoodRows(base.rows, candidate.rows));
	let cluster = null;
	if (clusterFile) {
		const ids = opts.cluster.split(",");
		const unknown = ids.filter(id => !clusterFile.clusters.some(c => c.id === id));
		if (unknown.length) { console.error(`land-check: no cluster ${unknown.join(", ")} in ${opts.clusters}`); process.exit(2); }
		const names = [...new Set(clusterFile.clusters.filter(c => ids.includes(c.id)).flatMap(c => c.rows.map(e => e.name)))];
		cluster = { ids, rows: names.length, moved: clusterMove(names, base.rows, candidate.rows) };
	}
	let certificates = null;
	const risers = distinct(found.filter(r => r.kind !== "lost match"));
	if (risers.length && opts["base-exe"]) {
		const byName = new Map(base.rows.map(r => [r.name, r]));
		certificates = [];
		for (const name of risers) {
			try { certificates.push(await chaosCertificate(byName.get(name), path.resolve(opts["base-exe"]), path.resolve(opts["candidate-exe"]))); }
			catch (error) { certificates.push({ name, certified: false, error: error.message.split("\n")[0] }); }
		}
	}
	const { verdict, reasons } = verdictOf({ offDiffering: off, found, certificates: certificates && new Map(certificates.map(c => [c.name, c])) });
	const report = { verdict, reasons, off, found, notComparable: notComparable?.length ?? 0, good: [base.rows.filter(r => good(r.status)).length, candidate.rows.filter(r => good(r.status)).length], cluster, certificates };
	console.log(landCheckText(report));
	if (opts.json) fs.writeFileSync(opts.json, JSON.stringify(report, null, 1));
	process.exit(verdict === "PASS" ? 0 : verdict === "REVIEW" ? 3 : 1);
}
