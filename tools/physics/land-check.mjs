#!/usr/bin/env node
// The review checklist of a physics change as one command with one verdict. Advisory: the merge train's gates are not
// changed by it and stay fail-closed, and the agent still signs the why file.
//
//   node tools/physics/land-check.mjs --base <main board> --candidate <board> [--off <board>]
//     [--clusters <clusters.json> --cluster <id>[,<id>...]] [--base-exe <exe> --candidate-exe <exe>] [--json <file>]
//
// Boards are board folders (their nextgen/ board is read when present) or scoreboard.json files, all from one scorer.
//   1. kill switch: --off is the candidate exe scored with its kill switch off. Every row must be byte-identical to the
//      base board's (JSON of each row).
//   2. lost rows: no exact or within-spread base row may be lost (regressions.mjs "lost match").
//   3. regressions: regressions.mjs's count, by kind.
//   4. cluster: the named clusters' rows (from clusters.mjs --json on the base board) before and after: closed, departing
//      later, unchanged, departing earlier, lost.
//   5. chaos certificates, one per riser (a regression other than a lost match), when both exes are given: ree runs the
//      scene with each exe at the row's primary birth phase, finds the frame where the two arms part, and gives each
//      arm's distance to the nearest Studio take there and their ratio. Printed for the why file only.
// Verdict: PASS (kill switch identical, nothing lost, no regression), REVIEW (only risers, each certified as already off
// Studio where the arms part), FAIL (anything else). Exit 0, 3 and 1; 2 when the boards cannot be compared.
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { execFileSync } from "node:child_process";
import { fileURLToPath, pathToFileURL } from "node:url";
import { regressions } from "./regressions.mjs";
import { readBoard } from "./clusters.mjs";

const good = status => status === "exact" || status === "within-spread";
const key = row => `${row.name}|${row.context}`;

// 1. Rows of the kill-switch-off board that are not byte-identical to the base board's.
export function killSwitchDiff(baseRows, offRows) {
	const base = new Map(baseRows.map(r => [key(r), JSON.stringify(r)]));
	const off = new Map(offRows.map(r => [key(r), JSON.stringify(r)]));
	const differing = [];
	for (const k of new Set([...base.keys(), ...off.keys()])) if (base.get(k) !== off.get(k)) differing.push(k.split("|")[0]);
	return differing;
}

// 4. Where each cluster row went: closed (exact or within spread), later (first departure later), same, earlier, lost
// (no longer on the board).
export function clusterMove(names, baseRows, candidateRows) {
	const base = new Map(baseRows.map(r => [r.name, r])), cand = new Map(candidateRows.map(r => [r.name, r]));
	const moved = { closed: [], later: [], same: [], earlier: [], lost: [] };
	for (const name of names) {
		const b = base.get(name), c = cand.get(name);
		if (!c) { moved.lost.push(name); continue; }
		if (good(c.status)) { moved.closed.push(name); continue; }
		const [fb, fc] = [b?.first?.frame, c.first?.frame];
		if (Number.isInteger(fb) && Number.isInteger(fc) && fc !== fb) (fc > fb ? moved.later : moved.earlier).push(name);
		else moved.same.push(name);
	}
	return moved;
}

export function verdictOf({ offDiffering, found, certificates }) {
	const reasons = [];
	if (offDiffering && offDiffering.length) reasons.push(`kill switch off changes ${offDiffering.length} row(s)`);
	const lost = found.filter(r => r.kind === "lost match");
	if (lost.length) reasons.push(`${lost.length} exact or within-spread row(s) lost`);
	const risers = found.filter(r => r.kind !== "lost match");
	if (reasons.length) return { verdict: "FAIL", reasons };
	if (!risers.length) return { verdict: "PASS", reasons: offDiffering ? [] : ["kill switch not checked (no --off board)"] };
	const uncertified = risers.filter(r => !certificates?.get(r.name)?.offStudio);
	if (uncertified.length) return { verdict: "FAIL", reasons: [`${uncertified.length} riser(s) without a chaos certificate showing both arms already off Studio`] };
	return { verdict: "REVIEW", reasons: [`${risers.length} riser(s), each with both arms off Studio where they part: sign the why file`] };
}

// 5. One riser's chaos certificate. Needs the scene's truth (readTruth) and both exes.
export async function chaosCertificate(row, baseExe, candidateExe) {
	const here = path.dirname(fileURLToPath(import.meta.url));
	const imp = f => import(pathToFileURL(path.join(here, f)).href);
	const { scenariosDirect, reeRun, useSolver } = await imp("scenario.mjs");
	const truthMod = await imp("truth.mjs"), { parseTrace } = await imp("trace.mjs"), { firstBitDifference } = await imp("precision.mjs");
	useSolver("nextgen");
	truthMod.useExpected("nextgen");
	const [s] = scenariosDirect([row.name]);
	const side = row.context === "client" ? "client" : "server";
	const birth = row.sides?.[side]?.birthPhase ?? {};
	const scratch = fs.mkdtempSync(path.join(os.tmpdir(), "land-check-"));
	try {
		fs.mkdirSync(path.join(scratch, "empty"), { recursive: true });
		const run = reeRun(s, scratch, ["--physics", "on"]);
		fs.writeFileSync(run.harness, run.text);
		// Each birth-phase group the board scored (world phase, birth ticks, its takes), the primary one first.
		const groups = (birth.groups?.length ? birth.groups : [{ worldPhase: birth.primaryWorldPhase ?? 0, effective: { birthTicks: birth.primaryTicks } }])
			.map(g => ({ worldPhase: g.worldPhase ?? 0, ticks: g.effective?.birthTicks, takes: g.takes }))
			.sort((x, y) => (y.worldPhase === birth.primaryWorldPhase) - (x.worldPhase === birth.primaryWorldPhase));
		const arm = (exe, group) => {
			const env = { ...process.env, REE_PHYSICS: "1", REE_PHYSICS_SOLVER: "nextgen", REE_PHYSICS_WORLD_PHASE: String(group.worldPhase) };
			if (Number.isFinite(group.ticks)) env.REE_PHYSICS_BIRTH_TICKS = String(group.ticks); else delete env.REE_PHYSICS_BIRTH_TICKS;
			const out = execFileSync(exe, ["run", "--harness", run.harness, ...run.args], { env, encoding: "utf8", maxBuffer: 1 << 28, stdio: ["ignore", "pipe", "pipe"] });
			// (the harness prints @done after the trace's PH-END footer)
			const lines = JSON.parse(out.slice(out.indexOf("{"))).output.filter(o => o.kind === "print").flatMap(o => o.message.split("\n"));
			const footer = lines.findIndex(line => line.startsWith("PH-END "));
			return parseTrace((footer >= 0 ? lines.slice(0, footer + 1) : lines).join("\n"), s.frames, s.perfFrom);
		};
		let a, b, part, group;
		for (group of groups) {
			[a, b] = [arm(baseExe, group), arm(candidateExe, group)];
			part = firstBitDifference(b, a, s.frames);
			if (part) break;
		}
		if (!part) return { name: row.name, parted: false, offStudio: false, note: `the arms do not part in any of ${groups.length} birth-phase group(s): another change moved this row` };
		const all = truthMod.decode(s, truthMod.readTruth(s), side);
		const takes = group.takes?.length ? group.takes.map(n => all[n - 1]).filter(Boolean) : all;
		const distance = (trace, frame) => {
			let best = Infinity;
			for (const take of takes) {
				let worst = 0;
				for (const [label, item] of take.items) {
					const t = item.rows?.get?.(frame), r = trace.items.get(label)?.rows?.get?.(frame);
					if (!Array.isArray(t) || !Array.isArray(r) || item.kind !== "f") continue;
					worst = Math.max(worst, Math.hypot(r[0] - t[0], r[1] - t[1], r[2] - t[2]));
				}
				best = Math.min(best, worst);
			}
			return best;
		};
		const [db, dc] = [distance(a, part.frame), distance(b, part.frame)];
		return { name: row.name, parted: true, worldPhase: group.worldPhase, frame: part.frame, body: part.label, field: part.field, baseDistance: db, candidateDistance: dc,
			ratio: db > 0 ? dc / db : null, offStudio: db > 0 && dc > 0 };
	} finally {
		fs.rmSync(scratch, { recursive: true, force: true });
	}
}

const fmt = v => (typeof v === "number" ? (v === 0 ? "0" : Math.abs(v) < 1e-3 || Math.abs(v) >= 1e4 ? v.toExponential(3) : String(+v.toPrecision(4))) : String(v));

export function landCheckText(report) {
	const lines = [`LAND-CHECK: ${report.verdict}${report.reasons.length ? ` (${report.reasons.join("; ")})` : ""}`];
	lines.push(report.off == null ? "1. kill switch off: not checked (give --off <board>)"
		: `1. kill switch off: ${report.off.length ? `${report.off.length} row(s) differ from the base: ${report.off.slice(0, 5).join(", ")}` : "identical to the base board, row for row"}`);
	const lost = report.found.filter(r => r.kind === "lost match");
	lines.push(`2. exact or within-spread rows lost: ${lost.length}${lost.length ? ` (${lost.slice(0, 5).map(r => r.name).join(", ")})` : ""}`);
	const kinds = {};
	for (const r of report.found) kinds[r.kind] = (kinds[r.kind] ?? 0) + 1;
	lines.push(`3. regressions: ${report.found.length}${report.found.length ? ` (${Object.entries(kinds).map(([k, n]) => `${k} ${n}`).join(", ")})` : ""}; not comparable: ${report.notComparable}`);
	lines.push(`   board: exact or within spread ${report.good[0]} -> ${report.good[1]}`);
	if (report.cluster) {
		const m = report.cluster.moved;
		lines.push(`4. cluster ${report.cluster.ids.join(",")} (${report.cluster.rows} rows): closed ${m.closed.length}, departing later ${m.later.length}, unchanged ${m.same.length}, departing earlier ${m.earlier.length}, lost ${m.lost.length}`);
	} else lines.push("4. cluster: not given (--clusters <clusters.json> --cluster <id>)");
	if (report.certificates?.length) {
		lines.push("5. chaos certificates (for the why file):");
		for (const c of report.certificates) lines.push(c.error ? `   ${c.name}: not certified (${c.error})` : !c.parted ? `   ${c.name}: ${c.note}`
			: `   ${c.name}: arms part at frame ${c.frame} (world phase ${c.worldPhase}, ${c.body} ${c.field}); distance to Studio there: base ${fmt(c.baseDistance)}, candidate ${fmt(c.candidateDistance)}, ratio ${c.ratio == null ? "-" : fmt(c.ratio)}${c.offStudio ? "" : " (base still on Studio: not chaos)"}`);
	} else if (report.found.some(r => r.kind !== "lost match")) lines.push("5. chaos certificates: not made (give --base-exe and --candidate-exe)");
	return lines.join("\n");
}

function parseArgs(argv) {
	const opts = {};
	for (let i = 0; i < argv.length; i++) {
		const a = argv[i];
		if (["--base", "--candidate", "--off", "--clusters", "--cluster", "--base-exe", "--candidate-exe", "--json"].includes(a)) opts[a.slice(2)] = argv[++i];
		else if (a === "--help" || a === "-h") opts.help = true;
		else throw new Error(`unknown argument ${a}`);
	}
	return opts;
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
	const usage = "usage: node tools/physics/land-check.mjs --base <main board> --candidate <board> [--off <board>] [--clusters <clusters.json> --cluster <id>[,<id>]] [--base-exe <exe> --candidate-exe <exe>] [--json <file>]";
	let opts;
	try { opts = parseArgs(process.argv.slice(2)); } catch (error) { console.error(error.message + "\n" + usage); process.exit(2); }
	if (opts.help || !opts.base || !opts.candidate) { console.log(usage); process.exit(opts.help ? 0 : 2); }
	const base = readBoard(opts.base).board, candidate = readBoard(opts.candidate).board;
	if ((base.solver ?? "legacy") !== (candidate.solver ?? "legacy") || base.studio !== candidate.studio || (base.scoreVersion ?? 1) !== (candidate.scoreVersion ?? 1)) {
		console.error("land-check: the boards must use the same solver, Studio pin and score version.");
		process.exit(2);
	}
	const off = opts.off ? killSwitchDiff(base.rows, readBoard(opts.off).board.rows) : null;
	const found = regressions(candidate.rows, base.rows), notComparable = found.notComparable;
	let cluster = null;
	if (opts.clusters && opts.cluster) {
		const ids = opts.cluster.split(",");
		const all = JSON.parse(fs.readFileSync(opts.clusters, "utf8")).clusters;
		const names = [...new Set(all.filter(c => ids.includes(c.id)).flatMap(c => c.rows.map(e => e.name)))];
		cluster = { ids, rows: names.length, moved: clusterMove(names, base.rows, candidate.rows) };
	}
	let certificates = null;
	const risers = found.filter(r => r.kind !== "lost match");
	if (risers.length && opts["base-exe"] && opts["candidate-exe"]) {
		const byName = new Map(candidate.rows.map(r => [r.name, r]));
		certificates = [];
		for (const r of risers.filter((r, i) => risers.findIndex(x => x.name === r.name) === i)) {
			try { certificates.push(await chaosCertificate(byName.get(r.name), path.resolve(opts["base-exe"]), path.resolve(opts["candidate-exe"]))); }
			catch (error) { certificates.push({ name: r.name, error: error.message.split("\n")[0] }); }
		}
	}
	const { verdict, reasons } = verdictOf({ offDiffering: off, found, certificates: certificates && new Map(certificates.map(c => [c.name, c])) });
	const report = { verdict, reasons, off, found, notComparable: notComparable?.length ?? 0, good: [base.rows.filter(r => good(r.status)).length, candidate.rows.filter(r => good(r.status)).length], cluster, certificates };
	console.log(landCheckText(report));
	if (opts.json) fs.writeFileSync(opts.json, JSON.stringify(report, null, 1));
	process.exit(verdict === "PASS" ? 0 : verdict === "REVIEW" ? 3 : 1);
}
