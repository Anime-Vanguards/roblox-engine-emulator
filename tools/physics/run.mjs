#!/usr/bin/env node
import fs from "node:fs";
import fsp from "node:fs/promises";
import os from "node:os";
import path from "node:path";
import { spawn, spawnSync } from "node:child_process";
import { createHash } from "node:crypto";
import { zstdDecompressSync } from "node:zlib";
import { fileURLToPath } from "node:url";
import { zstdCompressSync } from "node:zlib";
import { StringDecoder } from "node:string_decoder";
import { runBatch } from "../parity/run.mjs";
import { compareNativeBranches, nativeBranchEvidence, matchesWarm } from "./branch-scoring.mjs";
import { here, scenarios, scenariosAsync, scenariosDirect, rEngineRun, studio, solver, digest, useSolver, oneClientCount } from "./scenario.mjs";
import { attestedSession, solverTraceScene, throughQueue } from "./capture.mjs";
import { HARNESS_ENV } from "./harness.mjs";
import { useExpected, truthPath, atomic, budget, bytes, bytesAsync, cacheDirectory, cachedResidueSessions, publishCaptures, compactCorpus, decode, keepAcceptedTakes, prefetchTruths, protectFixture, readPrefetchedTimingTruth, readPrefetchedTruth, readTimingTruth, readTruth, recordedTimings, referenceLocation, restoreCapture, restoreStoredCapture, resumeTakes, storeMeasuredClocks, saveCaptures, timingTakes } from "./truth.mjs";
import { partialMotionSummary } from "./partial-motion.mjs";
import { pairedBoards } from "./solver-boards.mjs";
import { explainedRegressions, regressionLines, regressions, regressionThresholds } from "./regressions.mjs";
import { measuredPhysicalClock } from "./body-history.mjs";
import { ArchiveUnavailable } from "./archive.mjs";
import { gatedMembers } from "./security.mjs";
import { parseTrace, compare, quantities, withSamplesFrom } from "./trace.mjs";
import { readBand, remoteViews, scoreRemoteViews, unknownOwners } from "./remote-band.mjs";
import { firstBitDifference } from "./precision.mjs";
import { localPerformance, performance as timePhysics, performanceFromCohorts } from "./performance.mjs";
import { heavyCpuPercent, referenceClockGhz, storedTiming, timingFlag, timingLaneNotice } from "./timing-host.mjs";
import { cohortEvidence, compactCohorts, importCohorts } from "./cohorts.mjs";
import { compareBirthPhases, phaseGroups, replayBirthPhases } from "./birth-comparison.mjs";
import { prepareTimeComparison } from "./time-alignment.mjs";
import { setupDeltas, setupYields, creationInventory, birthMeasurement, stepMeasurement, timeResidue } from "./birth.mjs";
import { distributionGrid, distributionMarkdown, latestDiagnostic, scoreDistributions } from "./score-distribution.mjs";
import { rowFile, rowMemory, rowMeta } from "./row-file.mjs";
import { indexEntry, writeIndex } from "./board-index.mjs";
import { joinPool, jobQueue, poolOff } from "./board-pool.mjs";
import { sessionYield } from "./session-yield.mjs";
import { pass1SkipOff, replaysAlone, skippedRun, standInRun } from "./pass1-skip.mjs";
import { clockMemo } from "./truth-slab.mjs";
import { flushPack, getRow, packDirectory, packOff, putRow, scorePack } from "./score-pack.mjs";
import { addStage, profileStages, profiling, stage, stageLine } from "./stage-profile.mjs";
import { migrateScoreCache, readCachedRow, runKey, sceneKey, scoreCacheDirectory, scoreCacheOff, scorerDigest, writeCachedRow } from "./score-cache.mjs";

const statuses = ["error", "diverged", "within-spread", "exact"];
const passes = status => ["exact", "within-spread"].includes(status);
const read = f => JSON.parse(fs.readFileSync(f, "utf8"));
const measuredTiming = perf => Number.isFinite(perf?.observedRatio ?? perf?.ratio);
const fmt = n => Number.isFinite(n) ? String(+n.toPrecision(4)) : "—";
let command = "node tools/physics/run.mjs";
const guide = [
	`${command} run                    Score all captured scenarios`,
	`${command} run --solver both      Compare both solvers on the same scenarios`,
	`${command} run --canary           Score a 60-scene stratified probe set in the foreground`,
	`${command} run --sweep-env R_ENGINE_A=1,R_ENGINE_B=1+R_ENGINE_C=2   Score one exe under each switch set, compared with the base`,
	`${command} capture                Capture missing or stale scenarios twice`,
	`${command} explain group/name     Print the first difference side by side`,
	`${command} perf                   Time the performance scenarios`,
	`${command} capture --solver nextgen group/name   Record the Next Generation Physics Solver`,
	`${command} capture group/name --solver nextgen --solver-setting Default --streaming 256`,
	`${command} capture group/name --solver nextgen --stepping Fixed --touches-use-collision-groups on`,
].join("\n");

// --scenes <file>: the scenes to select, one per line ("#" starts a comment), such as tools/physics/canary/nextgen.txt.
export function sceneList(file) {
	const names = fs.readFileSync(path.resolve(file), "utf8").split(/\r?\n/).map(line => line.replace(/#.*/, "").trim()).filter(Boolean);
	if (!names.length) throw new Error(`--scenes ${file} lists no scenes.`);
	return names;
}

// Every option, one row each and sorted by name, so changes that add options touch different lines. arity 0 is a flag
// (opts[name] = true); arity 1 takes the next argument, which must not start with "--", and stores it as opts[name]
// unless the row has its own handler(opts, value). initial is the value before parsing; range [min, max] is checked as
// a whole number after parsing; leading lets the option come before the verb (suggested commands put the solver first).
export const optionTable = [
	{ name: "birth-ticks", arity: 1 },
	{ name: "birth-witness", arity: 0 },
	{ name: "body", arity: 1 },
	{ name: "canary", arity: 0 },
	{ name: "capture", arity: 0 },
	{ name: "ci", arity: 0 },
	{ name: "creation-residue", arity: 1 },
	{ name: "decimal", arity: 0 },
	{ name: "explain", arity: 1 },
	{ name: "explained", arity: 1 },
	{ name: "fg", arity: 0 },
	{ name: "fluid-forces", arity: 1, leading: true },
	{ name: "full", arity: 0 },
	{ name: "help", arity: 0 },
	{ name: "ignore-exclusive", arity: 0 },
	{ name: "import-timing", arity: 1 },
	{ name: "independent-clock", arity: 0 },
	{ name: "json", arity: 1 },
	{ name: "no-birth-witness", arity: 0 },
	{ name: "no-solver-trace", arity: 0 },
	{ name: "out", arity: 1 },
	{ name: "pending", arity: 0 },
	{ name: "perf", arity: 0 },
	{ name: "previous", arity: 1 },
	{ name: "profile-stages", arity: 0 },
	{ name: "r-engine", arity: 1, handler: (opts, exe) => { opts.rEngine = exe; } },
	{ name: "r-engine-only", arity: 0 },
	{ name: "resume", arity: 1 },
	{ name: "scenes", arity: 1, handler: (opts, file) => opts.names.push(...sceneList(file)) },
	{ name: "sessions", arity: 1, initial: 1, range: [1, 8] },
	{ name: "solver", arity: 1, leading: true },
	{ name: "solver-setting", arity: 1, leading: true },
	{ name: "solver-trace", arity: 1 },
	{ name: "stepping", arity: 1, leading: true },
	{ name: "streaming", arity: 1, leading: true },
	{ name: "sweep-env", arity: 1, handler: (opts, value) => (opts.sweepEnv ??= []).push(value) },
	{ name: "takes", arity: 1, initial: 2, range: [2, 100] },
	{ name: "touches-use-collision-groups", arity: 1, leading: true },
	{ name: "workers", arity: 1, initial: 4, range: [1, 4] },
];
const optionByName = new Map(optionTable.map(row => [row.name, row]));

// Compact terminal reporting (default; --full or AV_COMPACT_BOARD=0 prints everything as before).
// Every full line goes to <out>/board.txt (or a temp file kept for a day without --out), while the terminal keeps all
// errors and warnings untrimmed, the scenario/timing/reference/band/canary/profile summaries, top-5 movers or top-5
// perf rows, a pointer to board.txt when lines are omitted, and Next: last. explain always prints in full.
export const compactMode = (opts, env = process.env) => !opts?.full && !opts?.explain && env.AV_COMPACT_BOARD !== "0";

const regPriority = { "lost match": 0, "remote band": 1, "earlier divergence": 2, "peak position": 3, "peak rotation": 4 };
function regSeverity(r) {
	if (r.kind === "earlier divergence") return (Number(r.base) || 0) - (Number(r.candidate) || 0);
	if (r.kind === "peak position" || r.kind === "peak rotation") {
		const b = Number(r.base) || 0, c = Number(r.candidate) || 0;
		return (c / Math.max(b, 1e-12)) * 1e6 + (c - b);
	}
	return 0;
}

// Ranked regressions (worst first) and improvements (best first) against a previous board of the same solver.
export function boardMovers(rows, priorRows, foundRegressions = []) {
	const regs = [...(foundRegressions ?? [])].sort((a, b) =>
		(regPriority[a.kind] ?? 9) - (regPriority[b.kind] ?? 9) || regSeverity(b) - regSeverity(a) || a.name.localeCompare(b.name, "en") || a.kind.localeCompare(b.kind, "en"));
	const base = new Map((priorRows ?? []).map(row => [row.name, row]));
	const improvements = [];
	const matched = r => passes(r.status) && r.timeCoverage !== "partial";
	const truth = r => r.reference?.sha256;
	for (const row of rows ?? []) {
		const before = base.get(row.name);
		if (!before) continue;
		if ((before.source && row.source && before.source !== row.source) || (truth(before) && truth(row) && truth(before) !== truth(row))) continue;
		if (!matched(before) && matched(row)) {
			improvements.push({ name: row.name, kind: "gained match", base: before.error ?? before.status, candidate: row.status, priority: 0, score: before.status === "diverged" ? 2 : 1 });
			continue;
		}
		if (before.status !== "diverged" || row.status !== "diverged") continue;
		const a = before.first?.frame, b = row.first?.frame;
		if (Number.isInteger(a) && Number.isInteger(b) && b > a) {
			improvements.push({ name: row.name, kind: "later divergence", base: a, candidate: b, priority: 1, score: b - a });
			continue;
		}
		const p = before.max?.position, q = row.max?.position;
		if (Number.isFinite(p) && Number.isFinite(q) && p >= regressionThresholds.factor * Math.max(q, 0) && p - q >= regressionThresholds.position)
			improvements.push({ name: row.name, kind: "lower peak position", base: p, candidate: q, priority: 2, score: (p / Math.max(q, 1e-12)) * 1e6 + (p - q) });
	}
	improvements.sort((a, b) => a.priority - b.priority || b.score - a.score || a.name.localeCompare(b.name, "en"));
	return { regressions: regs, improvements };
}

// Ranked perf rows (flagged first, then highest r-engine/Roblox ratio or r-engine ms/s) for compact --perf / --r-engine-only summaries.
export function topPerfRows(rows, limit = 5) {
	const score = r => {
		if (r.perf) return { flag: timingFlag(r.perf) ? 1 : 0, ratio: Number.isFinite(r.perf.ratio) ? r.perf.ratio : -1, ms: Number.isFinite(r.perf.rEngineMs) ? r.perf.rEngineMs : -1 };
		const sides = Object.values(r.bySide ?? {});
		return { flag: sides.some(d => timingFlag(d)) ? 1 : 0, ratio: -1, ms: Math.max(-1, ...sides.map(d => Number.isFinite(d.rEngineMs) ? d.rEngineMs : -1)) };
	};
	return [...rows].sort((a, b) => {
		const sa = score(a), sb = score(b);
		return sb.flag - sa.flag || sb.ratio - sa.ratio || sb.ms - sa.ms || a.name.localeCompare(b.name, "en");
	}).slice(0, limit);
}

function defaultBoardFile(opts, prefix = "") {
	if (opts?.out) return path.join(path.resolve(opts.out), prefix ? `${prefix}board.txt` : "board.txt");
	return path.join(os.tmpdir(), "r-engine-physics-boards", `${prefix}${new Date().toISOString().replace(/[:.]/g, "-")}-${process.pid}.txt`);
}

export function compactReport(file, { full = false, max = 30, env = process.env } = {}) {
	if (full || env.AV_COMPACT_BOARD === "0") {
		const finish = () => {};
		return Object.assign(finish, {
			active: false, file, finish,
			section(fullLines) { for (const l of fullLines) console.log(l); },
		});
	}
	const fileLines = [];
	const termLines = [];
	let omitted = 0;
	const orig = { log: console.log, error: console.error };
	const take = stream => (...args) => {
		for (const l of args.map(a => (typeof a === "string" ? a : String(a))).join(" ").split("\n")) {
			const entry = { stream, l };
			fileLines.push(entry);
			termLines.push(entry);
		}
	};
	console.log = take("log");
	console.error = take("error");
	const section = (fullLines, compactLines) => {
		const split = list => list.flatMap(s => String(s).split("\n"));
		const fl = split(fullLines), cl = split(compactLines);
		for (const l of fl) fileLines.push({ stream: "log", l });
		for (const l of cl) termLines.push({ stream: "log", l });
		omitted += Math.max(0, fl.filter(l => l.trim()).length - cl.filter(l => l.trim()).length);
	};
	const finish = () => {
		console.log = orig.log;
		console.error = orig.error;
		try {
			fs.mkdirSync(path.dirname(file), { recursive: true });
			fs.writeFileSync(file, fileLines.map(x => x.l).join("\n") + "\n");
			const dir = path.dirname(file), old = Date.now() - 86_400_000;
			if (path.basename(dir) === "r-engine-physics-boards") for (const n of fs.readdirSync(dir)) if (n.endsWith(".txt") && fs.statSync(path.join(dir, n)).mtimeMs < old) fs.unlinkSync(path.join(dir, n));
		} catch {}
		const must = x => x.stream === "error" || /^\d+ scenarios: |^\d+ timed (?:with|locally with) |(?:regressions?|improvements?) against the previous board|^Used \d+ full references|^band-scored: |^Next: |^Canary |^Profile: |^Stored measured step clocks |^Restored \d+ of |^Sweep over one r-engine build/.test(x.l);
		const keepWhole = x => x.stream === "error" || /^\d+ scenarios: |^\d+ timed (?:with|locally with) |^Next: /.test(x.l);
		const cut = x => (keepWhole(x) || x.l.length <= 300 ? x.l : x.l.slice(0, 297) + "...");
		const mustCount = termLines.filter(x => must(x) && x.l.trim()).length;
		const room = Math.max(0, max - 1 - mustCount);
		let extra = 0;
		const shown = termLines.filter(x => (must(x) && x.l.trim()) || (x.l.trim() && extra++ < room));
		const shownSet = new Set(shown);
		const hidden = omitted + termLines.filter(x => x.l.trim() && !shownSet.has(x)).length;
		const nextIdx = shown.length && /^Next: /.test(shown[shown.length - 1].l) ? shown.length - 1 : -1;
		const body = nextIdx >= 0 ? shown.slice(0, nextIdx) : shown;
		for (const x of body) (x.stream === "error" ? orig.error : orig.log)(cut(x));
		if (hidden > 0) orig.log(`... ${hidden} more line${hidden === 1 ? "" : "s"} in ${file} (--full prints them here; AV_COMPACT_BOARD=0 always does)`);
		if (nextIdx >= 0) orig.log(cut(shown[nextIdx]));
	};
	return Object.assign(finish, { active: true, file, finish, section });
}


export function options(argv) {
	// Suggested commands can put the solver before the verb.
	let leading = 0;
	while (optionByName.get(argv[leading]?.startsWith("--") ? argv[leading].slice(2) : null)?.leading && argv[leading + 1] && !argv[leading + 1].startsWith("--")) leading += 2;
	if (leading) argv = [...argv.slice(leading), ...argv.slice(0, leading)];
	const opts = { names: [], ...Object.fromEntries(optionTable.filter(row => "initial" in row).map(row => [row.name, row.initial])) };
	const verb = argv[0];
	if (["capture", "run", "score", "explain", "perf", "clock", "compact", "restore", "bodies", "help"].includes(verb)) {
		argv = argv.slice(1);
		if (verb === "explain") {
			if (!argv[0] || argv[0].startsWith("--")) throw new Error(`Choose a scenario, e.g. ${command} explain seed/ball-drop`);
			opts.explain = argv[0];
			argv = argv.slice(1);
		} else if (verb !== "run" && verb !== "score") opts[verb] = true;
	}
	for (let i = 0; i < argv.length; i++) {
		const arg = argv[i];
		if (!arg.startsWith("--")) { opts.names.push(arg); continue; }
		const row = optionByName.get(arg.slice(2));
		if (row?.arity === 0) opts[row.name] = true;
		else if (row?.arity === 1 && argv[i + 1] && !argv[i + 1].startsWith("--")) {
			if (row.handler) row.handler(opts, argv[++i]);
			else opts[row.name] = argv[++i];
		} else throw new Error(`Invalid or incomplete option ${arg}. Run ${command} help for the accepted options.`);
	}
	for (const { name, range } of optionTable) {
		if (!range) continue;
		const [min, max] = range;
		opts[name] = Number(opts[name]);
		if (!Number.isSafeInteger(opts[name]) || opts[name] < min || opts[name] > max) throw new Error(`--${name} must be ${min} through ${max}`);
	}
	if (opts.body && !opts.bodies) throw new Error("Use bodies <raw-take.json> --body name with an instrumented recording.");
	if (opts.bodies && (opts.names.length!==1 || opts.capture || opts.perf || opts.ci)) throw new Error("Choose one raw take, e.g. "+command+" bodies take.json --body cube --out cube.ndjson");
	if (opts.pending && !opts.capture) throw new Error("--pending requires --capture");
	if (opts["birth-ticks"] != null && (opts.capture || opts.perf || opts.clock || opts.restore || opts.compact || opts.ci))
		throw new Error("Use run or explain --birth-ticks N to select a native first-step count.");
	const phase = opts["birth-ticks"] ?? (!opts.capture && !opts.perf && !opts.ci ? process.env.R_ENGINE_PHYSICS_BIRTH_TICKS : null);
	if (phase != null) {
		if (!/^[0-7]$/.test(phase)) throw new Error("Choose a birth count from 0 through 7 fine steps.");
		opts.birthTicks = Number(phase);
		if (opts.out && path.resolve(opts.out) === here) throw new Error("Save a single-phase scoreboard in a separate --out directory.");
	}
	if (opts["independent-clock"]) opts["birth-witness"] = "independent";
	if (opts["birth-witness"] && (!opts.capture || opts.perf || opts.clock || opts["import-timing"]))
		throw new Error("Use capture --birth-witness group/name for an instrumented motion recording.");
	if (opts["no-birth-witness"] && (opts["birth-witness"] || !opts.capture || opts.perf))
		throw new Error("--no-birth-witness opts a motion capture out of the birth witness; it cannot combine with --birth-witness or --independent-clock.");
	// A motion capture records the birth witness unless told not to: without it the scorer cannot replay r-engine at
	// the take's world phase. `--pending` still treats an existing fixture without one as current unless
	// --birth-witness is given explicitly, so the default never recaptures the corpus.
	opts.requestedBirthWitness = opts["birth-witness"] ?? false;
	if (opts.capture && !opts.perf && !opts.clock && !opts["import-timing"] && !opts["no-birth-witness"]) opts["birth-witness"] ??= true;
	if (opts["creation-residue"] != null) {
		if (!opts["birth-witness"] || !/^[0-3](,[0-3])*$/.test(opts["creation-residue"]) || !opts.names.length || opts.pending || opts.resume)
			throw new Error("Use capture group/name --birth-witness --creation-residue 0..3 (or a list such as 0,1,2,3) for a fresh native phase control.");
		const residues = [...new Set(opts["creation-residue"].split(",").map(Number))];
		// More than one session per residue goes through the residue path even for one residue: it combines sessions.
		if (residues.length > 1 || opts.sessions > 1) opts.creationResidues = residues;
		else opts.creationResidue = residues[0];
	}
	// Without --creation-residue, --sessions is for loopback scenes only; captureLoopbackSessions checks the scenes.
	if (opts.sessions > 1 && (opts["solver-trace"] != null || !opts.creationResidues && (!opts.capture || opts.perf || opts.pending || opts.resume || !opts.names.length)))
		throw new Error(sessionsUse);
	if (opts["solver-trace"] != null) {
		opts.solver ??= "nextgen";
		if (!opts.capture || opts.perf || opts.resume || opts.pending || !opts.names.length || opts.solver !== "nextgen" || opts.creationResidues || opts["no-birth-witness"])
			throw new Error("Use capture group/name --solver nextgen --solver-trace <directory> [--creation-residue 0..3] for Studio's solver trace.");
	}
	if (opts["r-engine-only"] && (!opts.perf || opts.capture || opts.clock || opts.restore || opts.compact || opts.ci || opts.explain || opts.out))
		throw new Error("Use perf --r-engine-only [group/name] with --json file to save the local PH timings.");
	if (opts.restore && !opts.names.length) throw new Error("Choose the recordings to restore, e.g. node tools/physics/run.mjs restore seed/spinning-cube");
	if (opts.decimal && (!opts.compact || !opts.names.length)) throw new Error("Use compact --decimal with the names of the fixtures to store as readable decimal JSON");
	if (opts.resume && !opts.capture) throw new Error("Use capture --resume with the retained capture diagnostics directory");
	if (opts["import-timing"] && (!opts.capture || opts.names.length !== 1)) throw new Error("Use capture <scenario> --import-timing <recording manifest>");
	if (verb === "capture" && !opts.names.length && !opts.resume) opts.pending = true;
	if (opts["solver-setting"] != null || opts.streaming != null || opts.stepping != null || opts["touches-use-collision-groups"] != null || opts["fluid-forces"] != null) {
		opts.solver ??= "nextgen";
		if (opts.solver !== "nextgen") throw new Error("Startup settings require --solver nextgen.");
		opts.startup = { setting: opts["solver-setting"], radius: opts.streaming, method: opts.stepping, touchGroups: opts["touches-use-collision-groups"], fluid: opts["fluid-forces"] };
	}
	const scoring = !opts.capture && !opts.perf && !opts.clock && !opts.restore && !opts.compact && !opts.bodies && !opts.explain && !opts.help;
	if (opts.canary && (!scoring || opts.ci)) throw new Error(`Use ${command} run --canary [--solver nextgen] for the stratified probe set.`);
	if (opts.sweepEnv) {
		if (!scoring || opts.ci || opts.out || opts.previous || opts.solver === "both")
			throw new Error(`Use ${command} run [names] --sweep-env R_ENGINE_A=1,R_ENGINE_B=1+R_ENGINE_C=2 [--solver nextgen] [--json file]; a sweep writes no scoreboard.`);
		opts.sweep = sweepMatrix(opts.sweepEnv);
	}
	opts.solver ??= opts.ci && supportsNextgen(rEnginePath(opts)) ? "both" : "legacy";
	if (opts.solver === "both" && (opts.capture || opts.clock || opts.perf || opts.restore || opts.bodies || opts.explain || opts.compact)) throw new Error("Use --solver both with run or --ci.");
	if (opts.solver !== "legacy" && opts.solver !== "nextgen" && opts.restore) throw new Error("--solver " + opts.solver + " supports capture, clock, compact, run, explain and perf.");
	return opts;
}

function selected(all, names) {
	if (!names.length) return all;
	const set = new Set();
	for (const name of names) {
		let hits = all.filter(s => s.name === name || s.name.startsWith(name + "/"));
		if (!hits.length) {
			hits = all.filter(s => s.name.split("/").at(-1) === name);
			if (hits.length > 1) throw new Error(`ambiguous scenario ${name}; use group/name`);
		}
		if (!hits.length) throw new Error(`No scenario named ${name}. Use a path from tools/physics/scenarios, without .luau.`);
		for (const s of hits) set.add(s);
	}
	return [...set];
}

export function timingSelection(items, named) {
	return named ? items : items.filter(s => s.tags.has("perf"));
}

// --sweep-env: the R_ENGINE_* switch sets to score one exe under. Commas separate sets, `+` joins switches within a set, a
// bare name means NAME=1 and NAME= unsets it; the option can repeat. The first arm is always the caller's own
// environment ("base"), which the others are compared with.
const SWEEP_RESERVED = new Set(["R_ENGINE_BIN", "R_ENGINE_PHYSICS", "R_ENGINE_PHYSICS_SOLVER"]);
export function sweepMatrix(specs) {
	const arms = [{ label: "base", env: {} }];
	for (const set of specs.flatMap(spec => spec.split(",")).map(s => s.trim()).filter(Boolean)) {
		const env = {};
		for (const part of set.split("+").map(s => s.trim()).filter(Boolean)) {
			const [name, ...rest] = part.split("=");
			if (!/^R_ENGINE_[A-Z0-9_]+$/.test(name) || SWEEP_RESERVED.has(name))
				throw new Error(`--sweep-env takes R_ENGINE_* switches (not ${name || part}${SWEEP_RESERVED.has(name) ? ", which the harness sets" : ""}), e.g. R_ENGINE_A=1,R_ENGINE_B=1+R_ENGINE_C=2`);
			env[name] = rest.length ? rest.join("=") : "1";
		}
		const label = Object.entries(env).map(([k, v]) => k + "=" + v).join("+");
		if (label && !arms.some(a => a.label === label)) arms.push({ label, env });
	}
	if (arms.length < 2) throw new Error("--sweep-env needs at least one R_ENGINE_* switch set");
	return arms;
}

// --canary: a small probe set, `size` scenes stratified over the scenario groups (each group's share of the corpus,
// at least one), skipping the timing workloads. Within a group it alternates scenes the board or known.json counts
// as matched (they catch regressions) with known gaps and the rest (they catch improvements), in a fixed hash order.
export function canarySelection(items, { matched = new Set(), gaps = new Set(), untaken = new Set() } = {}, size = 60) {
	const pool = items.filter(s => !s.tags.has("perf") && !/^perf(-baseline)?\//.test(s.name) && !untaken.has(s.name));
	const groups = new Map();
	for (const s of pool) {
		const g = s.name.split("/")[0];
		if (!groups.has(g)) groups.set(g, []);
		groups.get(g).push(s);
	}
	const byHash = list => list.sort((a, b) => digest(a.name).localeCompare(digest(b.name)));
	const queues = new Map([...groups].map(([g, list]) => {
		const lanes = [byHash(list.filter(s => matched.has(s.name))), byHash(list.filter(s => !matched.has(s.name) && gaps.has(s.name))), byHash(list.filter(s => !matched.has(s.name) && !gaps.has(s.name)))];
		const order = [];
		while (lanes.some(l => l.length)) for (const lane of lanes) if (lane.length) order.push(lane.shift());
		return [g, order];
	}));
	const quota = new Map([...groups].map(([g, list]) => [g, Math.max(1, Math.floor(size * list.length / Math.max(1, pool.length)))]));
	const largest = () => [...groups.keys()].sort((a, b) => groups.get(b).length - groups.get(a).length || a.localeCompare(b));
	let total = [...quota.values()].reduce((a, b) => a + b, 0);
	for (const g of largest()) { while (total > size && quota.get(g) > 1) { quota.set(g, quota.get(g) - 1); total--; } }
	for (let grew = true; total < size && grew; ) {
		grew = false;
		for (const g of largest()) if (total < size && quota.get(g) < groups.get(g).length) { quota.set(g, quota.get(g) + 1); total++; grew = true; }
	}
	const chosen = new Set([...queues].flatMap(([g, order]) => order.slice(0, quota.get(g))));
	return items.filter(s => chosen.has(s));
}

const isNode = name => /^node(\.exe)?$/i.test(name ?? "");

// Why an interactive scoring run stays in the foreground, or null when it detaches. Gates and the merge train (their
// GATE_* environment, or AV_MERGETRAIN=1), CI, tests/physics.rs (--ci), runs already inside an agent job
// (AV_AGENT_JOB; AGENT_JOB_LINE/AGENT_JOB_CWD from older agent-job versions), anything that reads --json or checks
// --previous, and a run another node script started (it reads the --out board when the run returns) always wait for
// their scores. `parents` is parentNames()'s answer: undefined when not looked up yet, null when it could not be read.
export function foregroundReason(opts, env = process.env, { scenes = Infinity, parents } = {}) {
	if (env.AV_ASYNC_SCORE === "0") return "AV_ASYNC_SCORE=0";
	if (opts.fg) return "--fg";
	if (opts.ci) return "--ci";
	if (opts.json) return "--json";
	if (opts.previous || opts.explained) return "a regression check";
	if (opts.canary) return "--canary";
	if (opts.capture || opts.perf || opts.clock || opts.restore || opts.compact || opts.bodies || opts.explain || opts.help) return "not a scoring run";
	if (env.CI || env.GITHUB_ACTIONS) return "CI";
	if (env.AV_MERGETRAIN === "1" || env.GATE_WT || env.GATE_OUT || env.GATE_PHYSICS_WT) return "merge train or gate";
	if (env.AV_AGENT_JOB || env.AGENT_JOB_LINE || env.AGENT_JOB_CWD) return "already an agent job";
	if (![env.AV_AGENT_ID, env.T3CODE_THREAD_ID, env.CLAUDE_CODE_SESSION_ID].some(Boolean)) return "not an agent session";
	if (scenes <= 20) return `${scenes} scenes`;
	if (parents === null) return "parent process unknown";
	if (parents && (isNode(parents[0]) || (/^(cmd\.exe|sh)$/i.test(parents[0] ?? "") && isNode(parents[1])))) return "started by a node script";
	return null;
}

// The executable name of this process's parent, and of its parent too when the parent is the shell a script's
// execSync starts (cmd.exe, sh): ["bash.exe"] for an agent's shell, ["node.exe"] or ["cmd.exe", "node.exe"] for a
// node script. Null when it cannot be read. Windows: one CIM query through PowerShell (about 2 s), so only runs that
// would otherwise detach ask.
export function parentNames(pid = process.ppid) {
	try {
		if (process.platform === "win32") {
			const query = `$p = Get-CimInstance Win32_Process -Filter "ProcessId=${Number(pid)}"; $n = @($p.Name); ` +
				`if ($p.Name -ieq 'cmd.exe') { $n += (Get-CimInstance Win32_Process -Filter ("ProcessId=" + $p.ParentProcessId)).Name }; $n -join '|'`;
			const r = spawnSync("powershell.exe", ["-NoProfile", "-NonInteractive", "-Command", query], { encoding: "utf8", windowsHide: true, timeout: 20_000 });
			const names = r.status === 0 ? r.stdout.trim().split("|").filter(Boolean) : [];
			return names.length ? names : null;
		}
		const read = p => {
			const m = /^\s*(\d+)\s+(.+?)\s*$/.exec(spawnSync("ps", ["-o", "ppid=,comm=", "-p", String(p)], { encoding: "utf8" }).stdout ?? "");
			return m && { ppid: Number(m[1]), name: path.basename(m[2]) };
		};
		const parent = read(pid);
		if (!parent) return null;
		return parent.name === "sh" ? [parent.name, read(parent.ppid)?.name ?? ""] : [parent.name];
	} catch {
		return null;
	}
}

function agentJobPath() {
	if (process.env.R_ENGINE_PHYSICS_AGENT_JOB) return process.env.R_ENGINE_PHYSICS_AGENT_JOB;
	for (let dir = here; ; dir = path.dirname(dir)) {
		const folder = path.join(dir, ".tools");
		const found = fs.existsSync(folder) && fs.readdirSync(folder).map(name => path.join(folder, name, "tools", "agent-job.mjs")).find(f => fs.existsSync(f));
		if (found) return found;
		if (dir === path.dirname(dir)) return null;
	}
}

// Starts this run again with --fg as a detached agent job and prints where its log and result land, plus the
// zero-build task the agent's tracks give it meanwhile. Returns false (run in the foreground) when it cannot.
async function detachRun(argv, opts) {
	if (foregroundReason(opts, process.env)) return false;
	const scenes = opts.names.length ? selected(await scenariosAsync(), opts.names).length : Infinity;
	if (foregroundReason(opts, process.env, { scenes })) return false;
	if (foregroundReason(opts, process.env, { scenes, parents: parentNames() })) return false;
	const agentJob = agentJobPath();
	if (!agentJob) return false;
	const stamp = new Date().toISOString().replace(/[:.]/g, "-");
	const log = path.join(os.tmpdir(), "r-engine-physics-runs", `${stamp}-${process.pid}.log`), exit = log + ".exit.json";
	// agent-job's `run` starts the job outside this shell, prints its start line (stderr) and the agent's next task
	// (stdout), then waits; this process relays those lines and leaves, and the job runs on.
	const child = spawn(process.execPath, [agentJob, "run", "--log", log, "--", process.execPath, fileURLToPath(import.meta.url), ...argv, "--fg"],
		{ cwd: process.cwd(), detached: true, stdio: ["ignore", "pipe", "pipe"], windowsHide: true });
	let out = "", err = "", ended = null;
	child.stdout.on("data", d => { out += d; });
	child.stderr.on("data", d => { err += d; });
	child.on("close", code => { ended = code ?? 1; });
	child.on("error", error => { err += error.message; ended = 1; });
	const deadline = Date.now() + 30_000;
	while (ended === null && !/agent-job: started/.test(err) && Date.now() < deadline) await new Promise(r => setTimeout(r, 50));
	if (!/agent-job: started detached/.test(err)) {
		// Not started outside this shell (or not at all): follow it here to the end, as a foreground run would.
		console.error(`Scoring in the foreground through agent-job: ${err.trim().split("\n")[0] || "no start line"}`);
		child.stdout.pipe(process.stdout);
		child.stderr.pipe(process.stderr);
		process.stdout.write(out);
		while (ended === null) await new Promise(r => setTimeout(r, 200));
		process.exitCode = ended;
		return true;
	}
	await new Promise(r => setTimeout(r, 500)); // (the start lines follow the start line at once)
	const quote = s => `"${s}"`;
	console.log(`Scoring ${Number.isFinite(scenes) ? scenes : "the whole corpus of"} scenes as a detached job; --fg or AV_ASYNC_SCORE=0 keeps a run in the foreground.`);
	console.log(`  log: ${log}`);
	console.log(`  wait: node ${quote(agentJob)} wait --exit ${quote(exit)}   status: node ${quote(agentJob)} status --exit ${quote(exit)}`);
	const lines = out.split(/\r?\n/).filter(Boolean);
	for (const line of lines.length ? lines : [`DETACHED job=${path.basename(log)}. Work on something else meanwhile; check the status command after each unit of work.`]) console.log(line);
	child.stdout.destroy();
	child.stderr.destroy();
	child.unref();
	return true;
}

const statusRank = Object.fromEntries(statuses.map((s, i) => [s, i]));

// --sweep-env: scores the selection once per switch set with the same exe (each arm a --fg --json run in this
// process), then prints each arm's totals and the scenes whose outcome moved against the base arm.
async function sweep(argv, opts) {
	const skip = new Set(["--sweep-env", "--json"]);
	const base = argv.filter((arg, i) => !skip.has(arg) && !skip.has(argv[i - 1]) && arg !== "--fg");
	const compact = compactMode(opts);
	const dir = fs.mkdtempSync(path.join(os.tmpdir(), "r-engine-physics-sweep-"));
	const arms = [];
	const fullArmLog = [];
	let exitCode = 0;
	try {
		for (const [i, arm] of opts.sweep.entries()) {
			if (!compact) console.log(`== sweep arm ${i + 1}/${opts.sweep.length}: ${arm.label}`);
			const before = Object.fromEntries(Object.keys(arm.env).map(k => [k, process.env[k]]));
			for (const [k, v] of Object.entries(arm.env)) { if (v === "") delete process.env[k]; else process.env[k] = v; }
			const file = path.join(dir, i + ".json"), started = Date.now();
			process.exitCode = 0;
			const origLog = console.log;
			const captured = [];
			if (compact) console.log = (...a) => captured.push(a.map(x => (typeof x === "string" ? x : String(x))).join(" "));
			try { await main([...base, "--fg", ...(compact ? ["--full"] : []), "--json", file]); }
			finally {
				console.log = origLog;
				for (const [k, v] of Object.entries(before)) { if (v === undefined) delete process.env[k]; else process.env[k] = v; }
			}
			exitCode ||= process.exitCode ?? 0;
			const report = read(file);
			const seconds = (Date.now() - started) / 1000;
			if (compact) {
				const t = report.totals;
				console.log(`== sweep arm ${i + 1}/${opts.sweep.length}: ${arm.label} (${t.exact} exact, ${t["within-spread"]} within, ${t.diverged} diverged, ${t.error} error, ${seconds.toFixed(0)} s)`);
				fullArmLog.push(`== sweep arm ${i + 1}/${opts.sweep.length}: ${arm.label}`, ...captured);
			}
			arms.push({ ...arm, seconds, build: report.build, totals: report.totals, rows: report.rows });
		}
	} finally {
		fs.rmSync(dir, { recursive: true, force: true });
	}
	if (new Set(arms.map(a => a.build)).size > 1) throw new Error("The sweep's arms ran different r-engine builds.");
	const fullResult = sweepTable(arms);
	const result = compact ? sweepTable(arms, { maxMovers: 5 }) : fullResult;
	if (compact) {
		const reportDone = compactReport(defaultBoardFile(opts, "sweep-"), { full: false });
		try {
			reportDone.section([...fullArmLog, ...fullResult.lines], result.lines);
		} finally {
			reportDone();
		}
	} else {
		for (const line of result.lines) console.log(line);
	}
	if (opts.json) atomic(path.resolve(opts.json), JSON.stringify({ solver: opts.solver, studio, build: arms[0]?.build, arms: result.arms }) + "\n");
	process.exitCode = exitCode;
}

export function sweepTable(arms, { maxMovers = 12 } = {}) {
	const baseRows = new Map(arms[0].rows.map(r => [r.name, r.status]));
	const width = Math.max(4, ...arms.map(a => a.label.length));
	const lines = [`Sweep over one r-engine build (${String(arms[0].build).slice(0, 12)}), ${arms[0].rows.length} scenes, ${arms.length} arms:`,
		`${"arm".padEnd(width)}  exact  within  diverged  error  better  worse    time`];
	const out = [];
	for (const arm of arms) {
		const moved = arm.rows.map(r => ({ name: r.name, from: baseRows.get(r.name), to: r.status })).filter(m => m.from && m.from !== m.to);
		const better = moved.filter(m => statusRank[m.to] > statusRank[m.from]), worse = moved.filter(m => statusRank[m.to] < statusRank[m.from]);
		const t = arm.totals;
		lines.push(`${arm.label.padEnd(width)}  ${String(t.exact).padStart(5)}  ${String(t["within-spread"]).padStart(6)}  ${String(t.diverged).padStart(8)}  ${String(t.error).padStart(5)}  ${(arm === arms[0] ? "-" : String(better.length)).padStart(6)}  ${(arm === arms[0] ? "-" : String(worse.length)).padStart(5)}  ${arm.seconds.toFixed(0).padStart(4)} s`);
		out.push({ label: arm.label, env: arm.env, seconds: arm.seconds, totals: t, better, worse });
	}
	for (const arm of out.slice(1)) for (const [kind, list] of [["better", arm.better], ["worse", arm.worse]]) if (list.length)
		lines.push(`${arm.label} ${kind}: ${list.slice(0, maxMovers).map(m => `${m.name} (${m.from}→${m.to})`).join(", ")}${list.length > maxMovers ? `, and ${list.length - maxMovers} more` : ""}`);
	return { lines, arms: out };
}

function capture(items, opts, scratch) {
	if (opts.creationResidue != null && (!items.length || items.some(s=>s.context!==items[0].context || s.context==="loopback")))
		throw new Error("Select one playing role for a targeted creation residue.");
	if (opts["import-timing"]) {
		if (items.length !== 1) throw new Error("Select the single scenario measured by the recording manifest");
		const e = importCohorts(items[0], opts["import-timing"]);
		console.log(`${items[0].name}: retained ${e.cohorts.length} cohort windows from ${Object.values(e.roles).reduce((n, ts) => n + ts.length, 0)} native takes.`);
		return;
	}
	if (opts["solver-trace"] != null) return traceCapture(items, opts, scratch);
	oneClientCount(items);
	const cache = cacheDirectory();
	if (opts.perf) items = timingSelection(items, opts.names.length > 0);
	const mode = opts.perf ? "timing" : "trace";
	if (opts.resume) {
		if (!cache) throw new Error("Set R_ENGINE_PHYSICS_TRUTH_CACHE to a writable directory to recover individual takes");
		const folder = path.resolve(opts.resume), native = attestedSession(folder, undefined, undefined, true);
		const manifest = read(path.join(folder, "capture.json")), errorFile = path.join(folder, "capture-errors.json");
		if (manifest.studio && manifest.studio !== studio) throw new Error("Resume with the same Studio startup settings as the original capture.");
		const errors = fs.existsSync(errorFile) ? read(errorFile) : null;
		items = items.filter(s => manifest.names.includes(s.name) && (!errors || Object.hasOwn(errors, s.name)));
		for (const s of items) keepAcceptedTakes(s, folder, manifest.takes, cache, mode, native.sessionId, true);
	}
	let restored = 0;
	if (opts.pending) items = items.filter(s => {
		try {
			const truth = opts.perf ? readTimingTruth(s) : readTruth(s, true);
			const takes = opts.perf ? recordedTimings(s, truth, cache) : truth.takes;
			const hasBirth = !opts.requestedBirthWitness || takes.every(t => Object.values(t).every(v => v.birth?.sessionId && v.birth.witness.sampleFormat===2 && v.creation && v.stepClock && v.bodyHistory && Boolean(v.stepClock.independent)===(opts["birth-witness"]==="independent")));
			if (takes.length >= opts.takes && hasBirth && (!opts.perf || !s.cohorts.length || takes.every(t => Object.values(t).every(v => v.timing?.series)))) return false;
		} catch { /* Missing or stale. */ }
		if (!restoreCapture(s, opts.takes, cache, opts.perf, undefined, opts["birth-witness"])) return true;
		restored++;
		return false;
	});
	if (restored) console.log(`Restored ${restored} measured scenarios from the local truth cache.`);
	const resumed = {};
	let accepted = 0;
	items = items.filter(s => {
		// A fresh session (loopback --sessions) takes no individual takes from earlier sessions: each set stays cold.
		const n = opts.creationResidue == null && !opts.freshSession ? resumeTakes(s, scratch, opts.takes, cache, mode, opts["birth-witness"]) : 0;
		accepted += n;
		if (n < opts.takes) { if (n) resumed[s.name] = n; return true; }
		if (!opts.resume && mode === "trace" && s.context === "client" && read(path.join(scratch, s.name, "0.json")).clock !== "frame") {
			resumed[s.name] = n;
			return true;
		}
		saveCaptures(s, scratch, opts.takes, cache);
		return false;
	});
	if (accepted) console.log(`Reused ${accepted} individually attested takes from earlier sessions.`);
	if (!items.length) { console.log("All selected truth is current."); return; }
	const manifest = path.join(scratch, "capture.json");
	atomic(manifest, JSON.stringify({ solver: opts.solver, startup: solver.startup, studio, names: items.map(s => s.name), takes: opts.takes, resumed, workers: opts.workers, scratch, timing: Boolean(opts.perf), birthWitness: opts["birth-witness"] || false, creationResidue:opts.creationResidue, rEngine: opts.rEngine && path.resolve(opts.rEngine) }));
	throughQueue(manifest, Boolean(opts.perf));
	const problems = read(path.join(scratch, "capture-errors.json"));
	for (const s of items) {
		if (problems[s.name]) continue;
		try { saveCaptures(s, scratch, opts.takes, cache); }
		catch (err) { problems[s.name] = err.message; }
	}
	// Probe scenes keep Studio's solver trace from a traced session of their own, after publishing (traceProbeTakes).
	const probes = solver.name === "nextgen" && !opts.perf && !opts["no-solver-trace"] ? items.filter(s => solverTraceScene(s) && !problems[s.name]) : [];
	if (probes.length) {
		try { for (const note of traceProbeTakes(probes, opts, scratch, cache)) console.log(note); }
		catch (error) { console.log(`Note: solver traces not kept: ${error.message}`); }
	}
	if (Object.keys(problems).length) throw new Error(Object.entries(problems).map(([name, error]) => name + ": " + error).join("\n"));
	console.log(`${items.length} scenarios, ${opts.takes} takes each, ${bytes()} bytes of truth`);
}

// capture --solver-trace: Studio's own solver trace for each take, written to the chosen directory and never
// published as truth (the trace slows Studio's physics, so a traced take may keep an irregular cadence).
// One file per take holds the trace lines between its BEGIN and END markers, with PHX <scene> take <n> attempt
// <a> PRE|POST <frame> markers for every PH; the raw take beside it carries the clock, cadence and birth witness.
// The world tick a traced scene joined, relative to PH1: the witness body made with the scene integrates `ticks`
// fine (1/240 s) steps of gravity from its PH0 state to the end of PH1, so it joined that many fine ticks before
// PH1's last solve ended. That anchors each island's per-solve start ticks to the take's clock.
export function traceBirth(witness) {
	if (!witness) return null;
	let measured;
	try { measured = birthMeasurement(witness); } catch (error) { return { ticks: null, reason: error.message }; }
	return { ticks: measured.ticks, ...(measured.reason ? { reason: measured.reason, verticalTicks: measured.verticalTicks } : {}),
		worldPhase: measured.worldPhase ?? null, sceneDgt: witness.sceneDgt ?? null, ph1Dt: witness.dt, setupPosts: witness.setupPosts,
		meaning: "fine 1/240 s ticks the scene's free witness body integrated from PH0 to the end of PH1: it joined the world that many ticks before PH1's last solve ended" };
}

// Why a take's trace holds no solver lines. Studio's solver trace logs only solves of islands with contact or joint
// rows: a body in free flight, or a Humanoid held at its hip height on non-colliding legs, gives none however long it
// runs (drop/ball-corner-low's first line is at PH 9, its first contact; fuzz-reduce-c1/r1199-rod and the R6 rig of
// r1234-nocrate give none at all, on either clock). The ARMED marker tells that apart from a switch that did not take.
export function emptyTrace(tag, lines) {
	const armed = lines.find(line => line.includes(`PHX ${tag} ARMED`))?.split(`PHX ${tag} ARMED`)[1]?.trim().split(/\s+/);
	if (armed?.length && armed.every(value => /^true$/i.test(value)))
		return `${tag}: Studio solved no island with contact or joint rows in this take, so its solver trace is empty (both trace flags read back True). ` +
			"The trace logs only such solves: free flight and a Humanoid standing on its hip height give none. Trace a scene whose bodies touch or are jointed.";
	return `${tag}: no solver trace lines between the markers, and the trace flags read back ${armed?.length ? armed.join(" ") : "nothing"}: setfflag did not switch the trace on.`;
}

// A traced take against the scene's untraced Studio takes. The trace's FLog output can move an edit at PH n into another
// physics step than in the scored takes (seed-1581-noweld: the floor impact came after the PH12 weld), and then the
// solves in the .flog are not the ones the truth recorded. The take's own trajectory tells: it matches an untraced take
// at its creation residue bit for bit, or the frame where it leaves the closest one is reported.
export function traceAgreement(s, raw, truth) {
	const side = s.context;
	const traced = parseTrace(raw.sides[side], s.frames, s.perfFrom);
	const residue = timeResidue(raw.birth?.[side]?.sceneDgt);
	const residueOf = take => timeResidue(take?.[side]?.birth?.witness?.sceneDgt ?? take?.[side]?.birth?.sceneDgt);
	const same = decode(s, truth, side).map((trace, i) => ({ take: i + 1, trace, residue: residueOf(truth.takes[i]) }))
		.filter(t => residue == null || t.residue == null || t.residue === residue);
	if (!same.length) return { compared: 0, residue };
	let closest = null;
	for (const t of same) {
		const first = firstBitDifference(traced, t.trace, s.frames);
		if (!first) return { compared: same.length, residue, matches: t.take };
		if (!closest || first.frame > closest.frame) closest = { take: t.take, frame: first.frame, label: first.label, field: first.field };
	}
	return { compared: same.length, residue, firstDifference: closest };
}

export function agreementText(agreement) {
	if (!agreement) return "no untraced truth to compare";
	if (agreement.error) return `not compared with the untraced takes (${agreement.error})`;
	if (!agreement.compared) return `no untraced take at residue ${agreement.residue} to compare`;
	if (agreement.matches) return `matches untraced take ${agreement.matches} bit for bit`;
	const d = agreement.firstDifference;
	return `WARNING: leaves every untraced take at its residue (closest, take ${d.take}, from PH ${d.frame}, ${d.label} ${d.field}): ` +
		"the trace moved this take's physics, so solves from that PH on are not the scored run's";
}

function traceCapture(items, opts, scratch) {
	if (!items.length || items.some(s => s.context !== "server")) throw new Error("capture --solver-trace records server scenes.");
	const out = path.resolve(opts["solver-trace"]);
	fs.mkdirSync(out, { recursive: true });
	const manifest = path.join(scratch, "capture.json");
	atomic(manifest, JSON.stringify({ solver: opts.solver, startup: solver.startup, studio, names: items.map(s => s.name), takes: opts.takes, resumed: {}, workers: 1, scratch,
		timing: false, birthWitness: opts["birth-witness"] || true, creationResidue: opts.creationResidue, trace: true, rEngine: opts.rEngine && path.resolve(opts.rEngine) }));
	let failure = null;
	try { throughQueue(manifest, false); } catch (error) { failure = error; }
	const written = [], empty = [];
	for (const { s, n, raw, tag, section } of tracedTakes(items, opts.takes, scratch)) {
		if (!section?.complete) throw new Error(`${tag}: the solver trace has no BEGIN/END markers. Check that ${HARNESS_ENV}_FAST_LOG reached the server.`);
		// An empty take is reported, never written as an empty .flog; the other takes and scenes still publish theirs.
		if (!section.solved) { empty.push(emptyTrace(tag, section.armed ? [section.armed] : [])); continue; }
		const target = path.join(out, s.name);
		fs.mkdirSync(target, { recursive: true });
		fs.copyFileSync(section.file, path.join(target, n + ".flog"));
		let agreement = null;
		try { agreement = traceAgreement(s, raw, readTruth(s)); }
		catch (error) { if (error.message !== "missing truth") agreement = { error: error.message }; }
		atomic(path.join(target, n + ".json"), JSON.stringify({ ...raw, traceBirth: traceBirth(raw.birth?.server), traceAgreement: agreement }));
		// (the clock the take's session ran: "frame" once its witness passed and its frames were held)
		written.push(`${s.name} take ${n + 1}: ${section.lines} lines, ${raw.clock === "frame" ? "frame-locked" : `${raw.clock ?? "unknown"} clock, not frame-locked`}, residue ${timeResidue(raw.birth?.server?.sceneDgt)}, ${agreementText(agreement)}`);
	}
	fs.rmSync(path.join(scratch, "trace-sections"), { recursive: true, force: true });
	for (const line of written) (line.includes("WARNING") ? console.warn : console.log)(line);
	// An empty trace (no island with contact or joint rows) is a note: that scene has no solve to compare.
	for (const note of empty) console.log("Note: " + note);
	console.log(`Solver traces in ${out}; nothing was published as truth.`);
	if (failure) throw failure;
}

// Studio's solver-trace log, split by take without ever holding it whole: one session's log runs to hundreds of MB
// (measure-constraints/pivot-startup-threshold alone wrote 151 MB for 2 takes) and one string stops at ~512 MB. The
// lines of each wanted tag, from its BEGIN marker to its END marker, stream into <dir>/<n>.flog (n: the tag's index).
// Returns tag -> { file, lines, solved (a solver line in it), armed (its ARMED line), complete (BEGIN and END seen) }.
export function splitTraceLog(log, tags, dir) {
	const sections = new Map();
	for (const tag of tags) if (!sections.has(tag)) sections.set(tag, { tag, file: path.join(dir, sections.size + ".flog"), lines: 0, solved: false, armed: null, complete: false, fd: null, pending: [], size: 0 });
	fs.mkdirSync(dir, { recursive: true });
	const open = new Set();
	const flush = t => { if (t.pending.length) { fs.writeSync(t.fd, t.pending.join("")); t.pending = []; t.size = 0; } };
	const onLine = line => {
		const marker = line.includes("PHX ");
		if (marker) for (const t of sections.values()) {
			if (t.fd == null && !t.complete && line.includes(`PHX ${t.tag} BEGIN`)) { t.fd = fs.openSync(t.file, "w"); open.add(t); }
			else if (t.armed == null && line.includes(`PHX ${t.tag} ARMED`)) t.armed = line;
		}
		for (const t of open) {
			t.pending.push(line + "\n");
			t.size += line.length + 1;
			t.lines++;
			if (!t.solved && /PrimalConvergenceTrace|PrimalObjective/.test(line)) t.solved = true;
			if (t.size > 1 << 22) flush(t);
		}
		if (marker) for (const t of [...open]) if (line.includes(`PHX ${t.tag} END`)) {
			flush(t);
			fs.closeSync(t.fd);
			t.fd = null;
			t.complete = true;
			open.delete(t);
		}
	};
	const fd = fs.openSync(log, "r"), buffer = Buffer.alloc(1 << 23);
	try {
		let carry = "", read;
		const decoder = new StringDecoder("utf8");
		while ((read = fs.readSync(fd, buffer, 0, buffer.length, null)) > 0) {
			const parts = (carry + decoder.write(buffer.subarray(0, read))).split("\n");
			carry = parts.pop();
			for (const part of parts) onLine(part.endsWith("\r") ? part.slice(0, -1) : part);
		}
		carry += decoder.end();
		if (carry) onLine(carry.endsWith("\r") ? carry.slice(0, -1) : carry);
	} finally {
		fs.closeSync(fd);
		for (const t of open) { flush(t); fs.closeSync(t.fd); t.fd = null; }
	}
	const result = new Map();
	for (const { tag, file, lines, solved, armed, complete } of sections.values()) result.set(tag, { file, lines, solved, armed, complete });
	return result;
}

// Every traced take a session left in <scratch>, with its section of the session's trace log (splitTraceLog).
function tracedTakes(items, takes, scratch) {
	const list = [];
	for (const s of items) for (let n = 0; n < takes; n++) {
		const file = path.join(scratch, s.name, n + ".json");
		if (!fs.existsSync(file)) continue;
		const raw = read(file);
		if (raw.traceTag) list.push({ s, n, raw, tag: raw.traceTag });
	}
	const log = path.join(scratch, "solver-trace.log");
	const sections = list.length && fs.existsSync(log) ? splitTraceLog(log, list.map(t => t.tag), path.join(scratch, "trace-sections")) : new Map();
	return list.map(t => ({ ...t, section: sections.get(t.tag) ?? null }));
}

// Probe-group truth captures (capture.mjs solverTraceScene) also keep Studio's solver trace, from one extra take per
// scene in a session of its own once the truth is published. Truth sessions never trace: the trace's FLog output can
// move a take's physics (measure-constraints/plane-offset-clock left every untraced take from PH 1 on, 2026-12-07),
// so a traced take is never published as truth. Its trace is kept only when the take matches a published take at its
// residue bit for bit (keepSolverTraces); otherwise it is dropped with a note. A failure here is a note, never a lost
// capture.
export function traceProbeTakes(items, opts, scratch, cache) {
	if (!cache) return ["Solver traces not kept: set R_ENGINE_PHYSICS_TRUTH_CACHE to keep them."];
	const folder = path.join(scratch, "solver-trace");
	fs.mkdirSync(folder, { recursive: true });
	const manifest = path.join(folder, "capture.json");
	atomic(manifest, JSON.stringify({ solver: opts.solver, startup: solver.startup, studio, names: items.map(s => s.name), takes: 1, resumed: {}, workers: 1, scratch: folder,
		timing: false, birthWitness: opts["birth-witness"] || true, creationResidue: opts.creationResidue, trace: true, rEngine: opts.rEngine && path.resolve(opts.rEngine) }));
	let failure = null;
	try { throughQueue(manifest, false); } catch (error) { failure = error; }
	const notes = keepSolverTraces(items, folder, 1, cache);
	if (failure) notes.push(`Note: the traced session stopped early (${failure.message}); only the takes it finished were checked.`);
	return notes;
}

// The takes of a trace session go zstd-compressed into the truth cache, trace lines and raw take with its traceBirth
// and traceAgreement: <cache>/solver-trace/<studio>/<scene>/<clockId>-<n>.flog.zst and .json.zst (~0.6 MB a take, too
// big for the repository). Only a take bit-identical to a published take is kept, so a cached trace is always of a run
// the truth recorded. solve-diff.mjs reads them there by default. Returns notes.
export function keepSolverTraces(items, scratch, takes, cache, agree = (s, raw) => traceAgreement(s, raw, readTruth(s))) {
	if (!cache) return ["Solver traces not kept: set R_ENGINE_PHYSICS_TRUTH_CACHE to keep them."];
	const notes = [];
	let stored = 0, dropped = 0;
	for (const { s, n, raw, tag, section } of tracedTakes(items.filter(solverTraceScene), takes, scratch)) {
		if (!section?.complete) { notes.push(`Note: ${tag}: no solver-trace markers in the log; this take keeps no trace.`); continue; }
		if (!section.solved) { notes.push("Note: " + emptyTrace(tag, section.armed ? [section.armed] : [])); continue; }
		let agreement;
		try { agreement = agree(s, raw); } catch (error) { agreement = { error: error.message }; }
		if (!agreement?.matches) { dropped++; notes.push(`Note: ${tag}: trace not kept: ${agreementText(agreement)}.`); continue; }
		const target = path.join(cache, "solver-trace", studio, s.name), key = `${raw.clockId ?? "session"}-${n}`;
		fs.mkdirSync(target, { recursive: true });
		atomic(path.join(target, key + ".flog.zst"), zstdCompressSync(fs.readFileSync(section.file)));
		atomic(path.join(target, key + ".json.zst"), zstdCompressSync(Buffer.from(JSON.stringify({ ...raw, traceBirth: traceBirth(raw.birth?.server), traceAgreement: agreement }))));
		stored++;
	}
	fs.rmSync(path.join(scratch, "trace-sections"), { recursive: true, force: true });
	notes.unshift(`Solver traces: ${stored} take(s) kept in ${path.join(cache, "solver-trace", studio)}${dropped ? `; ${dropped} not kept: not bit-identical to a published take` : ""}.`);
	return notes;
}

// Several creation residues: one shared session per residue for the scenes the raw cache lacks at that residue,
// then one fixture per scene holding every recorded residue's takes. The scorer groups takes by residue and
// replays r-engine once per group, so a mechanism whose result depends on the creation phase is checked at each.
// A rerun after an interruption captures only what the cache still lacks.
const sessionsUse = "--sessions N keeps N cold sessions per creation residue: use capture group/name --creation-residue 0,1,2,3 --sessions 2, " +
	"or capture group/name --sessions 2 for loopback scenes, whose residue cannot be chosen.";

// --sessions N for loopback scenes. Their residue cannot be chosen (each role joins the world at its own), so each
// round captures one scene alone in one fresh session, until N sessions share the same server and client residues;
// then it publishes those N. Alone, so no warm take follows a different scene. It stops after 4N sessions per scene.
export function captureLoopbackSessions(items, opts, scratch) {
	if (!items.length || items.some(s => s.context !== "loopback")) throw new Error(sessionsUse);
	// The residue pair comes from the birth witness and a cold take from NextGen's take order: without either no
	// session would ever count, and every round would spend a Studio session.
	if (!opts["birth-witness"] || solver.name !== "nextgen")
		throw new Error("Loopback --sessions needs the birth witness and the NextGen solver: capture --solver nextgen group/name --sessions 2.");
	const cache = cacheDirectory();
	if (!cache) throw new Error("Set R_ENGINE_PHYSICS_TRUTH_CACHE to a writable directory to combine loopback sessions");
	const sessions = opts.sessions, rounds = 4 * sessions, problems = [];
	for (const [i, s] of items.entries()) {
		let found = loopbackResidues(s, opts.takes, cache, opts["birth-witness"], sessions);
		for (let round = 0; found.sets.length < sessions && round < rounds; round++) {
			console.log(`${s.name}: ${found.sets.length} of ${sessions} sessions at one server/client residue pair${found.key ? ` (${found.key})` : ""}; capturing fresh session ${round + 1} of up to ${rounds}.`);
			const folder = path.join(scratch, `loopback-${i}-${round}`);
			fs.mkdirSync(folder, { recursive: true });
			try { capture([s], { ...opts, freshSession: true }, folder); }
			catch (error) {
				problems.push(`${s.name}: ${error.message}`);
				console.error(`${s.name} incomplete: ${error.message}`);
				break;
			}
			found = loopbackResidues(s, opts.takes, cache, opts["birth-witness"], sessions);
		}
		if (!found.sets.length) { problems.push(`${s.name}: no session recorded`); continue; }
		publishCaptures(s, found.sets.flat());
		console.log(`${s.name}: published ${found.sets.length} sessions at server/client residues ${found.key}.`);
		if (found.sets.length < sessions) problems.push(`${s.name}: published with fewer than ${sessions} sessions at one residue pair (${found.key}: ${found.sets.length})`);
	}
	if (problems.length) throw new Error(problems.join("\n"));
}

// The server/client residue pair with the most cold sessions on record, the lowest pair on a tie.
export function loopbackResidues(s, count, cache, witness, sessions, recorded = cachedResidueSessions) {
	let best = { key: null, sets: [] };
	for (const server of [0, 1, 2, 3]) for (const client of [0, 1, 2, 3]) {
		const key = server + "/" + client, sets = recorded(s, count, cache, key, witness, sessions);
		if (sets.length > best.sets.length) best = { key, sets };
	}
	return best;
}

// --sessions N keeps N take sets per residue, each from its own fresh session (so each has a cold first take): a
// round captures one more session for every scene still short of N.
function captureResidues(items, opts, scratch) {
	const cache = cacheDirectory();
	if (!cache) throw new Error("Set R_ENGINE_PHYSICS_TRUTH_CACHE to a writable directory to combine creation residues");
	if (items.some(s => s.context !== items[0].context || s.context === "loopback"))
		throw new Error("Select one playing role for a targeted creation residue.");
	const witness = opts["birth-witness"], sessions = opts.sessions, problems = [];
	const recorded = (s, r) => cachedResidueSessions(s, opts.takes, cache, r, witness, sessions);
	for (const residue of opts.creationResidues) {
		for (let round = 0; round < sessions; round++) {
			const missing = items.filter(s => recorded(s, residue).length < sessions);
			console.log(`Residue ${residue}: ${items.length - missing.length} of ${items.length} scenarios already recorded` +
				(sessions > 1 ? ` in ${sessions} sessions.` : "."));
			if (!missing.length) break;
			// With --sessions, each scene runs alone: in a shared session only the first scene's take is cold, and the
			// sets of the others do not count (cachedResidueSessions).
			const batches = sessions > 1 ? missing.map(s => [s]) : [missing];
			let failed = false;
			for (const [b, batch] of batches.entries()) {
				const folder = path.join(scratch, `residue-${residue}${round ? "-" + round : ""}${batches.length > 1 ? "-" + b : ""}`);
				fs.mkdirSync(folder, { recursive: true });
				try { capture(batch, { ...opts, creationResidue: residue }, folder); }
				catch (error) {
					problems.push(`residue ${residue}: ${error.message}`);
					console.error(`Residue ${residue} incomplete: ${error.message}`);
					failed = true;
					break;
				}
			}
			if (failed) break;
		}
	}
	// A run that names only some residues publishes the cache's other residues too, so the fixture always carries
	// every residue on record instead of only the ones this run asked for.
	const others = [0, 1, 2, 3].filter(r => !opts.creationResidues.includes(r));
	const partial = [], short = [], kept = [];
	let published = 0;
	for (const s of items) {
		const sets = opts.creationResidues.map(r => [r, recorded(s, r)]).filter(([, found]) => found.length);
		if (!sets.length) continue;
		const extra = others.map(r => [r, recorded(s, r)]).filter(([, found]) => found.length);
		if (extra.length) kept.push(`${s.name} (${extra.map(([r]) => r).join(",")})`);
		publishCaptures(s, [...sets, ...extra].sort(([a], [b]) => a - b).flatMap(([, found]) => found.flat()));
		published++;
		if (sets.length < opts.creationResidues.length) partial.push(`${s.name} (${sets.map(([r]) => r).join(",")})`);
		const few = sets.filter(([, found]) => found.length < sessions);
		if (few.length) short.push(`${s.name} (${few.map(([r, found]) => `residue ${r}: ${found.length}`).join(", ")})`);
	}
	if (kept.length) console.log("Kept the residues already on record that this run did not capture: " + kept.join(", "));
	console.log(`${published} scenarios published with ${opts.takes} takes per residue${sessions > 1 ? ` from up to ${sessions} sessions each` : ""}, ${bytes()} bytes of truth.`);
	if (partial.length) problems.push("published without every residue: " + partial.join(", "));
	if (short.length) problems.push(`published with fewer than ${sessions} sessions: ` + short.join(", "));
	if (published < items.length) problems.push("no residue recorded: " + items.filter(s => !opts.creationResidues.some(r => recorded(s, r).length)).map(s => s.name).join(", "));
	if (problems.length) throw new Error(problems.join("\n"));
}

const SUMMARY_EXITS = [0, 1, 126];

// The board pool's job queue while a board runs (board-pool.mjs), null when the pool is off.
let boardJobs = null;
// While a board runs, its wait for exclusive timing sessions (session-yield.mjs), null when it does not wait.
let boardYield = null;

// Scenes scored per chunk (main()): about 140 MB of traces and decoded truths each on a full NextGen board.
const scoreChunk = 128;

// Longest-Processing-Time-First heuristic so heavy scenarios (e.g. perf/pile-3000,
// perf/pile-1000, perf/dominoes-500) start at t=0 rather than stalling the batch tail.
function scenarioWeight(s) {
	const name = s.name;
	let bodies = 1;
	const m = name.match(/(\d{3,4})/);
	if (m) bodies = Number(m[1]);
	let mult = 1;
	if (name.startsWith("perf/")) mult = 40;
	else if (name.startsWith("perf-baseline/")) mult = 12;
	else if (name.startsWith("chaos/")) mult = 10;
	else if (name.startsWith("measure-")) mult = 2;
	if (name.includes("asleep") || name.includes("resting")) mult *= 0.05;
	return s.frames * bodies * mult;
}

function readPhysicsSummary(summary) {
	const chunks = [];
	const errors = [];
	const messages = [];
	const packets = {};
	for (const entry of summary.output || []) {
		if (entry.kind === "print" && entry.message !== "@done") {
			const message = String(entry.message);
			const witness = /^PH-STEP (server|client) ([\s\S]*)$/.exec(message);
			if (witness) (packets[witness[1]] ??= []).push(witness[2]);
			else chunks.push(message);
		} else if (entry.kind !== "print") {
			const msg = String(entry.message);
			const nl = msg.indexOf("\n");
			messages.push(`${entry.side ? `${entry.side} ` : ""}${entry.kind}: ${nl < 0 ? msg : msg.slice(0, nl)}`);
		}
	}
	if (!summary.done) errors.push(`the probe did not finish (status ${summary.status}${summary.failure ? `: ${summary.failure}` : ""})`);
	const witnesses = Object.fromEntries(Object.entries(packets).map(([role,parts]) => [role,JSON.parse(parts.join(""))]));
	return { chunks, messages, errors, witnesses, physicsClock: summary.physicsClock, physicsClockBySide: summary.physicsClockBySide };
}

// Run all physics scenarios asynchronously through `r-engine run --batch -` in LPT order so
// heavy scenarios start immediately and Node can prefetch truth/archive files in parallel.
// Any job that does not complete cleanly in the batch falls back to `runBatch` (one-shot).
export async function runPhysicsBatchAsync(rEngine, items, scratch, extra, birthTicks, observeSteps = false, worldPhase = null) {
	if (!items.length) return [];
	const runSpecs = items.map(s => {
		if (!s.replayDt) return rEngineRun(s, scratch, extra, 1, false, observeSteps);
		const moments=[1/60];
		for (const delta of [...(s.setupDt ?? []), ...s.replayDt]) moments.push(moments.at(-1)+delta);
		const file=path.join(scratch,"physical-times-"+digest(JSON.stringify(moments))+".json");
		if (!fs.existsSync(file)) fs.writeFileSync(file,JSON.stringify(moments));
		return rEngineRun(s,scratch,[...extra,"--frame-times",file],1,false,observeSteps);
	});
	const controlledEnv={...process.env};
	if (items.every(s => s.replayFrameClock)) controlledEnv.R_ENGINE_FROZEN_CLOCK = "1";
	if (worldPhase != null) {
		delete controlledEnv.R_ENGINE_PHYSICS_BIRTH_TICKS;
		controlledEnv.R_ENGINE_PHYSICS_WORLD_PHASE=String(worldPhase);
	} else if (birthTicks != null) {
		delete controlledEnv.R_ENGINE_PHYSICS_WORLD_PHASE;
		controlledEnv.R_ENGINE_PHYSICS_BIRTH_TICKS=String(birthTicks);
	}
	const label = observeSteps || birthTicks != null || worldPhase != null ? "rEngineProcess.replay" : "rEngineProcess.pass1";
	const pass1 = birthTicks == null && worldPhase == null && !observeSteps;
	if (boardJobs) {
		// (jobs share a process only with jobs that need exactly this environment)
		const group = JSON.stringify(["R_ENGINE_FROZEN_CLOCK", "R_ENGINE_PHYSICS_WORLD_PHASE", "R_ENGINE_PHYSICS_BIRTH_TICKS", "RAYON_NUM_THREADS"].map(k => controlledEnv[k] ?? null));
		return Promise.all(items.map((s, idx) => {
			const key = s.name + (pass1 ? "|1" : "|r"), seconds = jobSeconds.known.get(key) ?? jobSeconds.estimate(s);
			const bodies = Number(s.name.match(/(\d{3,4})/)?.[1] ?? 4);
			const bytes = Math.max(8192, s.frames * Math.max(4, bodies) * 160);
			// (one physics thread per job: r-engine's results are the same with any number, and on a busy PC more threads made the
			// longest job slower, not faster: perf/pile-3000's replay took 121 s on one thread and 150-308 s on four)
			return boardJobs.submit({ weight: seconds, bytes, threads: 1, group, spec: runSpecs[idx], env: controlledEnv, pass1, key,
				run: async (packet, threads) => {
					const env = { ...packet[0].env };
					if (!env.RAYON_NUM_THREADS) env.RAYON_NUM_THREADS = String(threads);
					const results = await spawnBatch(rEngine, packet.map(j => j.spec), 1, env, label);
					for (const [k, job] of packet.entries()) {
						if (Number.isFinite(results.walls[k])) jobSeconds.seen.set(job.key, Math.max(results.walls[k], jobSeconds.seen.get(job.key) ?? 0));
						if (!results[k]) results[k] = runMissing(rEngine, [job.spec], [null], job.env, job.pass1)[0];
					}
					return results;
				} });
		}));
	}
	const orderedIndices = items.map((_, idx) => idx);
	if (items.length > 1) {
		const weights = items.map(scenarioWeight);
		orderedIndices.sort((a, b) => weights[b] - weights[a] || a - b);
	}
	const resultsByIdx = new Array(items.length).fill(null);
	const chunkSize = 1024;
	for (let start = 0; start < orderedIndices.length; start += chunkSize) {
		const slice = orderedIndices.slice(start, start + chunkSize);
		const workers = slice.length === 1 ? 1 : Math.max(1, Math.min(8, os.availableParallelism(), slice.length));
		// Avoid nested Rayon oversubscription when running multiple scenarios concurrently in one batch process.
		const batchEnv = { ...controlledEnv };
		if (workers > 1 && !batchEnv.RAYON_NUM_THREADS) batchEnv.RAYON_NUM_THREADS = "1";
		await boardYield?.wait();
		const results = await spawnBatch(rEngine, slice.map(idx => runSpecs[idx]), workers, batchEnv, label);
		slice.forEach((idx, k) => { resultsByIdx[idx] = results[k]; });
	}
	return runMissing(rEngine, runSpecs, resultsByIdx, controlledEnv, pass1);
}

// A scene's truth file as the score cache's key reads it (sceneKey: its hash, whether its archived object is present),
// from the board store when the file still has the size and modification time it had when it was last read; null when
// it has not been read like that (the board then reads it).
const fileRefKey = (s, st) => "file:" + JSON.stringify([truthPath(s), st.size, st.mtimeMs]);
function fileRef(pack, s) {
	let st;
	try { st = fs.statSync(truthPath(s)); } catch (error) { return error.code === "ENOENT" ? { missing: true } : null; }
	try {
		const raw = pack.get(fileRefKey(s, st));
		if (!raw) return null;
		const known = JSON.parse(raw.toString("utf8"));
		if (typeof known?.hash !== "string") return null;
		return { hash: known.hash, hashLF: known.hashLF, archivedFile: known.archivedFile ?? undefined,
			archivedBuf: known.archivedFile ? (fs.existsSync(known.archivedFile) ? true : null) : undefined };
	} catch { return null; }
}
function rememberFileRef(pack, s, entry) {
	if (!entry || entry.missing || entry.readErr || entry.archivedErr || typeof entry.hash !== "string") return;
	try {
		const st = fs.statSync(truthPath(s));
		pack.put("file", fileRefKey(s, st), Buffer.from(JSON.stringify({ hash: entry.hash, hashLF: entry.hashLF, archivedFile: entry.archivedFile ?? null }), "utf8"));
	} catch {}
}

// The NextGen board's list of its scenes' runs under --solver both ({ name: { failed, missing } }), once it is complete;
// null when that board ended without writing it.
async function pairedRunsFrom(file) {
	const peer = Number(process.env.AV_PAIRED_PEER_PID);
	const alive = pid => { try { process.kill(pid, 0); return true; } catch (error) { return error.code === "EPERM"; } };
	for (;;) {
		const gone = !(peer > 0) || !alive(peer);
		try {
			const list = JSON.parse(fs.readFileSync(file, "utf8"));
			if (list?.done && list.rows && typeof list.rows === "object") return new Map(Object.entries(list.rows));
		} catch {}
		if (gone) return null;
		await new Promise(resolve => setTimeout(resolve, 250));
	}
}

// Seconds each scene's run took on earlier boards of this solver (pass 1 and replay apart), from the board store: the
// queue runs the longest first and packs the short ones, and gives a scene of several seconds two or four workers for
// its physics steps (r-engine's parallel stages keep their order, so its trace is the same with any number). A scene not
// timed before is estimated from scenarioWeight, scaled by the timed ones.
const jobSeconds = { known: new Map(), seen: new Map(), estimate: s => 1e-6 * scenarioWeight(s) };
function loadJobSeconds(pack, name) {
	jobSeconds.known = new Map(); jobSeconds.seen = new Map();
	try {
		const raw = pack?.get("job-seconds:" + name);
		if (raw) jobSeconds.known = new Map(Object.entries(JSON.parse(raw.toString("utf8"))).filter(([, v]) => Number.isFinite(v)));
	} catch {}
	jobSeconds.estimate = s => 1e-6 * scenarioWeight(s);
}
function fitJobSeconds(items) {
	let seconds = 0, weight = 0;
	for (const s of items) {
		const v = jobSeconds.known.get(s.name + "|r") ?? jobSeconds.known.get(s.name + "|1");
		if (v != null) { seconds += v; weight += scenarioWeight(s); }
	}
	const scale = seconds > 0 && weight > 0 ? seconds / weight : 1e-6;
	jobSeconds.estimate = s => scale * scenarioWeight(s);
}
function saveJobSeconds(pack, name) {
	if (!pack || !jobSeconds.seen.size) return;
	const all = new Map([...jobSeconds.known, ...jobSeconds.seen]);
	pack.put("times", "job-seconds:" + name, Buffer.from(JSON.stringify(Object.fromEntries([...all].map(([k, v]) => [k, Math.round(v * 1000) / 1000]))), "utf8"));
}

// One `r-engine run --batch -` process over specs: each spec's result, null where the batch gave none.
async function spawnBatch(rEngine, specs, workers, env, label) {
	const results = new Array(specs.length).fill(null);
	results.walls = new Array(specs.length).fill(null);
	const fromEnvironment = Number(process.env.R_ENGINE_MAX_WALL_SECONDS?.trim() || NaN);
	const envTimeoutMs = Number(process.env.R_ENGINE_BATCH_TIMEOUT_MS?.trim() || NaN);
	let maxCapSeconds = 0;
	const jobs = specs.map((run, idx) => {
		const cap = Number.isFinite(fromEnvironment) ? fromEnvironment : 600 + 20 * run.seconds;
		if (cap > maxCapSeconds) maxCapSeconds = cap;
		return {
			id: String(idx),
			harness: run.text,
			args: [
				"--harness", run.harness,
				...run.args,
				...(run.args.includes("--max-output-bytes") ? [] : ["--max-output-bytes", String(256 * 1024 * 1024)]),
				...(cap > 0 && !run.args.includes("--max-wall-seconds") ? ["--max-wall-seconds", String(cap)] : []),
			],
		};
	});
	const waves = Math.ceil(jobs.length / workers);
	const perJobMs = maxCapSeconds > 0 ? maxCapSeconds * 1000 : 1200 * 1000;
	const supervisorTimeoutMs = Number.isFinite(envTimeoutMs) && envTimeoutMs > 0
		? envTimeoutMs
		: Math.min(2_147_483_647, Math.max(30_000, waves * perJobMs + 30_000));
	const payload = JSON.stringify({ workers, jobs });
	const spawnedAt = performance.now();
	const batchOut = await new Promise(resolve => {
		const child = spawn(rEngine, ["run", "--batch", "-"], {
			env,
			windowsHide: true,
			stdio: ["pipe", "pipe", "ignore"],
		});
		const outChunks = [];
		let outBytes = 0;
		let failed = false;
		const timer = setTimeout(() => {
			failed = true;
			try { child.kill("SIGKILL"); } catch {}
		}, supervisorTimeoutMs);
		child.stdout.on("data", chunk => {
			outBytes += chunk.length;
			if (outBytes <= 1024 * 1024 * 1024) outChunks.push(chunk);
			else {
				failed = true;
				try { child.kill("SIGKILL"); } catch {}
			}
		});
		child.stdin.on("error", () => {});
		child.on("error", () => { clearTimeout(timer); resolve(null); });
		child.on("close", code => {
			clearTimeout(timer);
			if (failed || code !== 0 || !outChunks.length) { resolve(null); return; }
			resolve(Buffer.concat(outChunks, outBytes));
		});
		child.stdin.end(payload);
	});
	addStage(label, performance.now() - spawnedAt, jobs.length);
	if (batchOut) {
		try {
			const raw = batchOut.toString("utf8");
			let end = raw.length;
			while (end > 0 && raw.charCodeAt(end - 1) <= 32) end--;
			const nl = raw.lastIndexOf("\n", end - 1);
			const parsed = JSON.parse(nl < 0 ? raw.slice(0, end) : raw.slice(nl + 1, end)).results || [];
			for (const entry of parsed) {
				if (entry && entry.summary && SUMMARY_EXITS.includes(entry.code)) {
					const idx = Number(entry.id);
					if (Number.isSafeInteger(idx) && idx >= 0 && idx < specs.length) {
						results[idx] = readPhysicsSummary(entry.summary);
						if (Number.isFinite(entry.wallSeconds)) { addStage("rEngineJobSeconds", entry.wallSeconds * 1000, 1); results.walls[idx] = entry.wallSeconds; }
					}
				}
			}
		} catch {}
	}
	return results;
}

// Specs a batch gave no result for run again on their own, as the board always did.
function runMissing(rEngine, specs, results, env, pass1) {
	const missingIndices = [];
	for (let i = 0; i < specs.length; i++) if (!results[i]) missingIndices.push(i);
	if (missingIndices.length) {
		if (pass1) {
			const fallback = runBatch(rEngine, missingIndices.map(i => specs[i]));
			for (let k = 0; k < missingIndices.length; k++) results[missingIndices[k]] = fallback[k];
		} else {
			for (const i of missingIndices) {
				const run = specs[i];
				fs.writeFileSync(run.harness, run.text);
				const one = spawnSync(rEngine, ["run", "--harness", run.harness, ...run.args], {
					env, encoding: "utf8", windowsHide: true,
					timeout: 300_000, maxBuffer: 256 * 1024 * 1024,
				});
				try {
					if (one.error || !SUMMARY_EXITS.includes(one.status)) throw one.error || new Error("r-engine exited " + one.status);
					results[i] = readPhysicsSummary(JSON.parse(one.stdout.trim().split("\n").at(-1)));
				} catch (error) { results[i] = { chunks: [], messages: [], errors: [error.message] }; }
			}
		}
	}
	return results;
}

export function timingSamplesKey(s, truth) {
	const samples = timingTakes(truth).map(t => Object.fromEntries(Object.entries(t).map(([side, { timing }]) => {
		const { series, observations, ...total } = timing;
		return [side, { timing: s.cohorts.length ? timing : total }];
	})));
	return digest(JSON.stringify([truth.studio, truth.scenarioHash, truth.preludeHash, samples]));
}

function takeClocks(s, truth, decoded) {
	return truth.takes.map((t,i) => Object.fromEntries(Object.entries(t).map(([side, v]) => {
		const trace = decoded[side][i];
		const schedule = trace.motionClock.dt?.map(Math.fround);
		const phases = trace.notes.get("creation-phase")?.filter(n=>n.frame === 0);
		const directPhase = /^\s*PH\.note\("creation-phase",\s*math\.round\(workspace\.DistributedGameTime\s*\*\s*240\)\s*%\s*4\)\s*$/m.test(s.text) &&
			phases?.length === 1 && /^[0-3]$/.test(phases[0].value) ? Number(phases[0].value) : null;
		const clock={ take:i+1, ...(v.order ? {order:v.order} : {}),
		clock: v.clock ?? "normal", role: v.role ?? side, ...(v.clockReason ? { reason: v.clockReason } : {}),
		...(directPhase == null ? {} : { recordedCreationResidue:directPhase, residueSource:"authored PH0 DistributedGameTime" }),
		...(v.birth ? { birth: v.birth } : {}),
		...(v.creation ? { bodyCreations:{ allocations:v.creation.allocations, workspaceEntries:v.creation.workspaceEntries,
			entryOnly:v.creation.entryOnly, residues:v.creation.residues } } : {}),
		...(v.stepClock ? { physicalSteps: { held:trace.motionClock.ticks.filter(n=>n===0).length, unknown:trace.motionClock.ticks.filter(n=>n==null).length, horizontalFrames:trace.motionClock.horizontalFrames?.length ?? 0, rawSha256:v.stepClock.rawSha256 } } : {}),
		};
		if (v.birth && schedule) {
			const setup=setupDeltas(v.birth.witness,v.creation?.table?.[1],v.clock === "frame");
			const yields=setupYields(v.birth.witness,v.creation?.table);
			// Takes whose setup frames fall in different CreateMeshPartAsync calls replay apart.
			clock.scheduleKey=digest(JSON.stringify([v.clock, v.birth.witness.setupPosts, setup, schedule, ...(yields?.length ? [yields] : [])]));
			clock.setupKnown=setup !== null;
			Object.defineProperty(clock,"setupSchedule",{value:setup});
			Object.defineProperty(clock,"setupYields",{value:yields});
			Object.defineProperty(clock,"schedule",{value:schedule});
		}
		return [side,clock];
	})));
}

// Prefetch, decompress, and pre-decode expected/archived truths into dense Float64Array takes
// while `r-engine` executes asynchronously in its child process, yielding periodically so stdout drains.
async function prepareTruthsAsync(items, keepFullTruthSet, prefetchedAlready = null) {
	const prefetched = prefetchedAlready ?? await prefetchTruths(items);
	const prepared = new Map();
	const yieldTick = () => new Promise(resolve => setImmediate(resolve));
	for (let j = 0; j < items.length; j++) {
		if (j > 0 && (j & 7) === 0) await yieldTick();
		const s = items[j];
		try {
			const truth = readPrefetchedTruth(s, prefetched);
			const sides = s.context === "loopback" ? ["server", "client"] : [s.context];
			const decodedBySide = {}, rawCache = cacheDirectory(), memo = clockMemo(s, prefetched.get(s.name), rawCache);
			for (const side of sides) decodedBySide[side] = decode(s, truth, side, rawCache, memo);
			memo?.save();
			const clocks = takeClocks(s,truth,decodedBySide);
			const keepFull = keepFullTruthSet.has(s);
			const timingKey = !keepFull && timingTakes(truth).length ? timingSamplesKey(s, truth) : null;
			prepared.set(s.name, {
				ok: true,
				decodedBySide,
				takesCount: truth.takes.length,
				scoringClass: truth.scoringClass,
				clocks,
				reference: referenceLocation(truth),
				timingKey,
				truth: keepFull ? truth : null,
			});
		} catch (error) {
			prepared.set(s.name, { ok: false, error });
		}
	}
	return { prefetched, prepared };
}

function score(s, ran, preparedEntry, prefetched, replays, requestedPhase) {
	if (ran.errors.length) throw new Error([...ran.errors, ...ran.messages.filter(m => /error/i.test(m)).slice(0, 3)].join("\n"));
	let decodedBySide, takesCount, clocks, reference, truth = null;
	if (preparedEntry) {
		if (!preparedEntry.ok) throw preparedEntry.error;
		({ decodedBySide, takesCount, clocks, reference, truth } = preparedEntry);
	} else {
		truth = readPrefetchedTruth(s, prefetched);
		decodedBySide = {};
		const rawCache = cacheDirectory(), memo = clockMemo(s, prefetched?.get(s.name), rawCache);
		for (const side of s.context === "loopback" ? ["server", "client"] : [s.context]) decodedBySide[side] = decode(s, truth, side, rawCache, memo);
		memo?.save();
		takesCount = truth.takes.length;
		clocks = takeClocks(s,truth,decodedBySide);
		reference = referenceLocation(truth);
	}
	const classes = new Set();
	const sides = {};
	// A loopback side's remote view (a body the other side simulates, seen through Studio's receive buffer) is taken
	// out of the exact comparison: r-engine and every take carry the first take's samples there. The band check below
	// scores it instead (remote-band.mjs).
	const views = s.context === "loopback" ? remoteViews(s, decodedBySide) : null;
	for (const side of s.context === "loopback" ? ["server", "client"] : [s.context]) {
		const mask = views?.remote[side];
		const takes = mask?.size ? decodedBySide[side].map(t => withSamplesFrom(t, decodedBySide[side][0], mask, s.frames)) : decodedBySide[side], roleClocks = clocks.map(t => t[side]);
		const replay = group => replays?.get(group.key) ?? ran;
		const actual = run => {
			if (run.errors.length) throw new Error(run.errors.join("\n"));
			const parsed = parseTrace(run.chunks ?? run.lines, s.frames, 1, s.context === "loopback" ? side + "> " : null);
			const trace = mask?.size ? withSamplesFrom(parsed, takes[0], mask, s.frames) : parsed;
			const witness = run.witnesses?.[side];
			if (witness?.samples && roleClocks.some(c => c.physicalSteps)) {
				const clock = measuredPhysicalClock(witness,s.frames);
				trace.motionClock = { source:"measured fine steps", ticks:clock.ticks, integrations:clock.integrations, horizontalFrames:clock.horizontalOnly, independent:clock.independent, dt:clock.dt, reasons:clock.reasons };
			}
			return trace;
		};
		const phaseEvidence = new Map();
		const compareSelection = (run,indices,phaseIndices = indices) => {
			const native = indices.map(i => takes[i]);
			if (solver.name !== "nextgen") return compare(s,actual(run),native);
			const key = phaseIndices.join(",");
			if (!phaseEvidence.has(key)) phaseEvidence.set(key, nativeBranchEvidence(s, phaseIndices.map(i=>takes[i]), phaseIndices.map(i=>roleClocks[i])));
			const evidence = phaseEvidence.get(key);
			classes.add(evidence.scoringClass);
			return compareNativeBranches(s,actual(run),native,indices.map(i=>roleClocks[i]),evidence);
		};
		sides[side] = compareBirthPhases(roleClocks, requestedPhase,
			(ticks,group) => {
				const run = replay(group);
				if (run.errors.length) throw new Error(`Birth replay ${ticks} failed: ${run.errors.join(", ")}`);
				const clock = run.physicsClockBySide?.[side] ?? run.physicsClock;
				if (!clock || !run.witnesses?.[side]) return clock;
				const witness=run.witnesses?.[side];
				const measured=witness && birthMeasurement(witness);
				const dt=witness?.samples && group.schedule && stepMeasurement(witness,s.frames).dt;
				const replaySetup = setupDeltas(witness);
				// A replay that waited in CreateMeshPartAsync calls must have entered each MeshPart on the take's frame.
				const replayYields = group.setupYields?.length ? setupYields(witness, creationInventory(witness.creations, s.frames)?.table) : null;
				const sameYields = !group.setupYields?.length || JSON.stringify(replayYields) === JSON.stringify(group.setupYields);
				const sameSetup = replaySetup != null && group.setupSchedule != null && sameYields &&
					replaySetup.length === group.setupSchedule.length &&
					replaySetup.every((value,i) => Math.fround(value) === Math.fround(group.setupSchedule[i]));
				const mismatch = dt?.findIndex((value,i) => Math.fround(value) !== Math.fround(group.schedule[i])) ?? -1;
				return { ...clock, measuredBirthTicks: measured?.ticks ?? measured?.horizontalBirthTicks ?? null, measuredWorldPhase:measured?.worldPhase ?? null,
					setupRecorded:group.setupSchedule != null,
					...(group.setupYields?.length ? {setupYields:group.setupYields, replaySetupYields:replayYields} : {}),
					setupDeltasConfirmed:sameSetup, replaySetupFrames:replaySetup?.length ?? null, expectedSetupFrames:group.setupSchedule?.length ?? null,
					setupPosts:witness.setupPosts, replayCallbacks:dt?.length ?? 0, expectedCallbacks:group.schedule?.length ?? 0,
					firstCallbackMismatch:mismatch < 0 ? null : {ph:mismatch + 1, measured:group.schedule[mismatch], replay:dt[mismatch]},
					scheduleConfirmed:Boolean(sameSetup && witness?.setupPosts===group.setupPosts && dt && dt.length===group.schedule.length && mismatch < 0) };
			},
			(ticks, indices, group, phaseIndices) => compareSelection(replay(group),indices,phaseIndices),
			() => compareSelection(ran,takes.map((_,i)=>i)),
			() => prepareTimeComparison(s.frames, actual(ran), takes).summary);
	}
	const results = Object.values(sides);
	const band = views && Object.keys(views.labels).length
		? scoreRemoteViews(s, views, decodedBySide, Object.fromEntries(["server", "client"].map(side => [side, parseTrace(ran.chunks ?? ran.lines, s.frames, 1, side + "> ")])), readBand(solver.key ?? solver.name))
		: null;
	if (band) for (const [side, remote] of Object.entries(band.sides)) sides[side].remote = remote;
	let status = results.some(r => r.status === "diverged") ? "diverged" : statuses.find(st => results.some(r => r.status === st));
	let first = Object.entries(sides).filter(([, r]) => r.first).map(([side, r]) => ({ side, ...r.first })).sort((a,b) => a.frame - b.frame)[0] ?? null;
	const errorReason = () => results.find(r => r.error === "incomplete birth-phase coverage")?.error ?? results.find(r=>r.error)?.error ?? "incomplete simulated-time coverage";
	let note = null;
	// A remote view outside its band is a divergence: the row is diverged (a band within it never makes a row pass).
	// An error underneath stays visible in the row's note.
	if (band?.row.status === "fail" && status !== "diverged") {
		if (status === "error") note = "band failed; masked owner view: " + errorReason();
		const [side, label, check] = Object.entries(band.sides).flatMap(([side, r]) => Object.entries(r.bodies).filter(([, c]) => c.status === "outside").map(([label, c]) => [side, label, c]))
			.sort((a, b) => (a[2].worst?.frame ?? Infinity) - (b[2].worst?.frame ?? Infinity))[0];
		status = "diverged";
		first ??= { side, frame: check.worst?.frame ?? null, label, field: "remote band", rEngine: check.worst?.distance ?? null, roblox: [check.allowed] };
	}
	const aggregate = field => Object.fromEntries(Object.keys(results[0][field]).map(k => {
		const values = results.map(r => r[field][k]).filter(Number.isFinite);
		return [k, values.length ? Math.max(...values) : null];
	}));
	const events = Object.fromEntries(["matched", "missing", "extra"].map(k => [k, results.reduce((sum,r) => sum + r.events[k], 0)]));
	const distributions = results.map(r => r.outcomeDistribution).filter(Boolean);
	const target = Math.max(takesCount, ...distributions.map(d => d.targetTakes));
	return { row: { name: s.name, context: s.context, frames: s.frames, tags: [...s.tags], takes: takesCount, clocks, reference,
		...(solver.name === "nextgen" ? {scoringClass: classes.size === 1 ? [...classes][0] : classes.size ? "mixed" : null, matchesBranchB:matchesWarm(results.map(r=>r.branches),results.every(r=>!r.error)),
			branchUnconfirmed:results.some(r=>r.branches?.primary === "unconfirmed")} : {}),
		bitExact:results.every(r=>r.status==="exact"&&r.precision?.bitExact) && band?.row.status !== "fail",
		maxUlp:Object.fromEntries(["position","rotation","linear","angular"].map(k=>{
			const values=results.map(r=>r.precision?.maxUlp[k]).filter(Number.isFinite);
			return [k,values.length?Math.max(...values):null];
		})),
		timeCoverage: results.every(r => r.alignment.coverage === "full") ? "full" : "partial",
		...(status === "error" ? { error: errorReason() } : {}), ...(note ? { note } : {}),
		...(distributions.length ? { sampling: { needsMoreTakes: distributions.some(d => d.needsMoreTakes), targetTakes: target,
			command: `${command} capture ${s.name} --takes ${target}` } } : {}),
		status, first, max: aggregate("max"), final: aggregate("final"), spread: aggregate("spread"), events, sides, ...(band ? { remoteBand: band.row } : {}), ...(unknownOwners(views) ? { ownerUnknown: unknownOwners(views) } : {}) }, truth };
}

// Stat-keyed cache for r-engine executable SHA-256 and --physics switch detection so repeated
// `run`/`explain` calls skip re-hashing the ~50 MB binary and spawning a probe process.
function inspectREngineBinary(rEngine, needDigest) {
	const cacheFile = path.join(os.tmpdir(), "r-engine-physics-bin-cache.json");
	let st;
	try { st = fs.statSync(rEngine); } catch (error) {
		throw new Error(`Build r-engine with cargo build --release, or pass --r-engine <executable> (${error.code})`);
	}
	const key = `${rEngine}|${st.size}|${Math.trunc(st.mtimeMs)}`;
	let cache = {};
	try { cache = read(cacheFile) || {}; } catch {}
	const hit = cache[key];
	if (hit && typeof hit.active === "boolean" && (!needDigest || typeof hit.build === "string")) {
		return { active: hit.active, build: needDigest ? hit.build : null };
	}
	const probe = spawnSync(rEngine, ["run", "--physics", "detect"], { encoding: "utf8", windowsHide: true });
	if (probe.error) throw new Error(`Build r-engine with cargo build --release, or pass --r-engine <executable> (${probe.error.code})`);
	const diagnostic = probe.stdout + probe.stderr;
	const active = /--physics[^\n]*\bon\b[^\n]*\boff\b/i.test(diagnostic);
	if (!active && !/(--harness.*required|unknown.*--physics)/i.test(diagnostic)) throw new Error("Cannot identify the r-engine physics switch: " + diagnostic.trim());
	const build = needDigest ? (hit?.build ?? digest(fs.readFileSync(rEngine))) : (hit?.build ?? null);
	try {
		const entries = Object.entries(cache).slice(-16);
		const next = Object.fromEntries(entries);
		next[key] = { active, ...(build ? { build } : {}) };
		atomic(cacheFile, JSON.stringify(next));
	} catch {}
	return { active, build: needDigest ? build : null };
}

function rEnginePath(opts) {
	return path.resolve(opts.rEngine || process.env.R_ENGINE_BIN || path.join(here, "../../target/release", process.platform === "win32" ? "r-engine.exe" : "r-engine"));
}

// Main's board, published once per landing by the team's merge train: a plain full board (`run [--solver …] --r-engine <exe>
// --out <dir>`) of an executable and a clean tools/physics tree that already have one is copied, not scored again.
// The executable is matched by its SHA-256, the tree by its git id. Any other option scores as usual, and so does a
// R_ENGINE_* switch or a truth cache other than the default one the board was scored against, saying why on stderr.
// AV_REUSE_MAIN_BOARD=0 always scores; R_ENGINE_PHYSICS_MAIN_BOARDS names the published boards' folder.
const PLAIN_RUN = new Set(["--r-engine", "--out", "--solver", "--workers"]);
const NEUTRAL_ENV = new Set(["R_ENGINE_BIN", "R_ENGINE_PHYSICS_TRUTH_CACHE", "R_ENGINE_PHYSICS_MAIN_BOARDS"]);

function publishedBoardsRoot(env) {
	if (env.R_ENGINE_PHYSICS_MAIN_BOARDS) return env.R_ENGINE_PHYSICS_MAIN_BOARDS;
	return null;
}

// The truth cache published boards are scored against: truth.mjs's default, with R_ENGINE_PHYSICS_TRUTH_CACHE unset.
function defaultTruthCache() {
	return null;
}

function sameTruthCache(env) {
	if (!env.R_ENGINE_PHYSICS_TRUTH_CACHE) return true;
	const fallback = defaultTruthCache();
	const norm = dir => (process.platform === "win32" ? path.resolve(dir).toLowerCase() : path.resolve(dir));
	return Boolean(fallback) && norm(env.R_ENGINE_PHYSICS_TRUTH_CACHE) === norm(fallback);
}

export function reusePublishedBoard(argv, opts, env = process.env) {
	if (env.AV_REUSE_MAIN_BOARD === "0" || !opts.rEngine || !opts.out) return null;
	for (let i = 0; i < argv.length; i += 1) {
		if (argv[i] === "run") continue;
		if (!PLAIN_RUN.has(argv[i])) return null;
		i += 1;
	}
	const root = publishedBoardsRoot(env);
	const out = path.resolve(opts.out);
	if (!root || !fs.existsSync(root) || out === here || out.startsWith(here + path.sep)) return null;
	const git = args => spawnSync("git", args, { cwd: here, encoding: "utf8", windowsHide: true });
	if (git(["status", "--porcelain", "--", "."]).stdout.trim()) return null;
	const tree = git(["rev-parse", "HEAD:tools/physics"]).stdout.trim().slice(0, 12);
	if (!/^[0-9a-f]{12}$/.test(tree)) return null;
	const boards = fs.readdirSync(root).filter(name => name.endsWith(`-${tree}`)).map(name => path.join(root, name));
	const metas = boards.map(dir => { try { return { dir, ...JSON.parse(fs.readFileSync(path.join(dir, "board.json"), "utf8")) }; } catch { return null; } }).filter(meta => meta?.exeSha256);
	if (!metas.length || !fs.existsSync(opts.rEngine)) return null;
	const exe = createHash("sha256").update(fs.readFileSync(opts.rEngine)).digest("hex");
	const hit = metas.find(meta => meta.exeSha256 === exe);
	const source = hit && (opts.solver === "both" ? hit.dir : path.join(hit.dir, opts.solver));
	if (!source || !fs.existsSync(path.join(source, "scoreboard.json"))) return null;
	const switches = Object.keys(env).filter(key => key.startsWith("R_ENGINE_") && !NEUTRAL_ENV.has(key));
	const why = switches.length ? `${switches.join(", ")} set`
		: !sameTruthCache(env) ? `R_ENGINE_PHYSICS_TRUTH_CACHE=${env.R_ENGINE_PHYSICS_TRUTH_CACHE} is not the truth cache main's board was scored against` : null;
	if (why) {
		console.error(`[run.mjs] not reusing published main board ${source}: ${why}; scoring`);
		return null;
	}
	fs.mkdirSync(out, { recursive: true });
	fs.cpSync(source, out, { recursive: true, filter: file => path.basename(file) !== "board.json" });
	console.error(`[run.mjs] reused published main board ${source} (main ${hit.sha12}, r-engine ${exe.slice(0, 12)}, tools/physics ${tree}; AV_REUSE_MAIN_BOARD=0 scores it again)`);
	return source;
}

function supportsNextgen(rEngine) {
	// (remembered per executable path, size and modification time, like inspectREngineBinary's probe; AV_BOARD_FAST=0: probed
	// every run)
	const fast = process.env.AV_BOARD_FAST !== "0";
	const cacheFile = path.join(os.tmpdir(), "r-engine-physics-solver-cache.json");
	let key = null, cache = {};
	if (fast) {
		try { const st = fs.statSync(rEngine); key = `${rEngine}|${st.size}|${Math.trunc(st.mtimeMs)}`; cache = read(cacheFile) || {}; } catch {}
		if (key && typeof cache[key] === "boolean") return cache[key];
	}
	const probe = spawnSync(rEngine, ["run", "--physics-solver", "detect"], { encoding: "utf8", windowsHide: true });
	if (probe.error) throw probe.error;
	const nextgen = /--physics-solver[^\n]*\blegacy\b[^\n]*\bnextgen\b/.test(probe.stdout + probe.stderr);
	if (key) try { atomic(cacheFile, JSON.stringify({ ...Object.fromEntries(Object.entries(cache).slice(-15)), [key]: nextgen })); } catch {}
	return nextgen;
}

export function regression(row, known, active, previouslyMatched = false) {
	if (known.matched.includes(row.name) || previouslyMatched) return !passes(row.status) || row.timeCoverage === "partial" || Boolean(row.reference && row.reference.coverage !== "full");
	if (row.error === "branch unconfirmed" || row.error === "missing birth witness" || row.error === "incomplete simulated-time coverage" || row.error === "incomplete birth-phase coverage") return false;
	if (row.reference?.coverage === "unavailable") return false;
	if (Object.hasOwn(known.gaps, row.name)) return row.status === "error";
	return active && row.status === "error" && row.error !== "missing truth";
}

export function updateKnown(known, previous, rows) {
	const matched = new Set(known.matched);
	for (const r of [...(previous?.rows ?? []), ...rows]) if (passes(r.status) && r.timeCoverage !== "partial" && (!r.reference || r.reference.coverage === "full")) matched.add(r.name);
	const gaps = { ...known.gaps };
	for (const r of rows) {
		if (r.error === "incomplete birth-phase coverage") {
			gaps[r.name] = "A complete comparison needs matching verified body birth phases on both engines.";
			continue;
		}
		if (r.error === "incomplete simulated-time coverage") {
			gaps[r.name] = "The shared observations fit, but the simulated-time comparison is incomplete.";
			continue;
		}
		if (r.status !== "diverged" || !r.first) continue;
		const f = r.first;
		gaps[r.name] = `${f.side} ${f.label} differs at frame ${f.frame} (${f.field}).`;
	}
	for (const name of matched) delete gaps[name];
	return { matched: [...matched].sort(), gaps: Object.fromEntries(Object.entries(gaps).sort(([a],[b]) => a.localeCompare(b, "en"))) };
}

function order(a, b) {
	return statuses.indexOf(a.status) - statuses.indexOf(b.status) || (b.max?.position ?? 0) - (a.max?.position ?? 0) || a.name.localeCompare(b.name, "en");
}

function outcomeCounts(row) {
	return Object.entries(row.sides ?? {}).flatMap(([side,r]) => {
		const d = r.outcomeDistribution;
		if (!d) return [];
		const counts = d.reason === "distinct endpoints"
			? d.classes.map(c => `${c.count} of ${d.total} ${c.label}`).join(", ")
			: `Final range across ${d.total} takes`;
		return [row.context === "loopback" ? side + " " + counts : counts];
	}).join(" / ");
}

function referenceSummary(rows) {
	const n = (storage, coverage) => rows.filter(r => r.reference?.storage === storage && r.reference.coverage === coverage).length;
	// (archive-only: fixtures kept as a reference to the local archive, which CI and the public page cannot score)
	const archiveOnly = rows.filter(r => r.reference?.storage === "local archive").length;
	return `Used ${n("repository","full")} full references from the repository and ${n("local archive","full")} from the local archive. ${n("local archive","unavailable")} archive objects unavailable; archive-only: ${archiveOnly}.`;
}

// The measured time comes first; a core's clock moves with the host's load, and only CPU-bound scenes follow it.
function atClock(perf) {
	return Number.isFinite(perf?.rEngineAtClockMs) ? `, r-engine ${fmt(perf.rEngineAtClockMs)} at a ${referenceClockGhz} GHz core clock` : "";
}

// Loopback rows whose remote views were checked against the receive-buffer band (remote-band.mjs), how many fell
// outside, and the frames whose owner neither the lag nor a scene note names (scored exactly on both sides).
function bandSummary(rows) {
	const scored = rows.filter(r => r.remoteBand), unknown = rows.filter(r => r.ownerUnknown);
	return `band-scored: ${scored.length} (${scored.filter(r => r.remoteBand.status === "fail").length} outside); owner unknown: ${unknown.reduce((n, r) => n + r.ownerUnknown.frames, 0)} frames in ${unknown.length} rows`;
}

function timeLabel(row) {
	return Object.entries(row.sides ?? {}).map(([side, result]) => {
		const a = result.alignment;
		if (!a) return "frame index";
		const coverage = a.coverage === "partial" ? `, partial (PH${a.lastGridFrame}/${a.requestedFrames})` : "";
		const phase = result.birthPhase;
		const counts = phase?.groups.filter(g => g.status || g.result).map(g => g.ticks) ?? [];
		const birth = phase ? ", birth " + (counts.length ? counts.join("/") + " ticks" : "unverified") : "";
		const channels = [...new Set((a.takes ?? []).map(t=>t.physical?.channel).filter(Boolean))];
		return (row.context === "loopback" ? side + " " : "") + a.method + (channels.length ? " ("+channels.join(", ")+")" : "") + coverage + birth;
	}).join(" / ");
}

function scoreSummary(totals, rows) {
	const missing = rows.filter(r => r.error === "missing truth").length;
	const partial = rows.filter(r => r.error === "incomplete simulated-time coverage").length;
	const phase = rows.filter(r => r.error === "incomplete birth-phase coverage").length;
	const unavailable = rows.filter(r => r.reference?.coverage === "unavailable").length;
	const unconfirmed = rows.filter(r => r.error === "branch unconfirmed").length;
	const unwitnessed = rows.filter(r => r.error === "missing birth witness").length;
	const phaseZero = rows.filter(r => r.birthWitness?.missing && r.status !== "error").length;
	const divergedPartial = rows.filter(r => r.status === "diverged" && r.timeCoverage === "partial").length;
	const other = totals.error - missing - partial - phase - unavailable - unconfirmed - unwitnessed;
	return `${totals.exact} exact, ${totals["within-spread"]} within spread, ${totals.diverged} diverged${divergedPartial ? ` (${divergedPartial} with incomplete time coverage)` : ""}, ${missing} missing capture${missing === 1 ? "" : "s"}, ${partial} unresolved time comparison${partial === 1 ? "" : "s"}` +
		(unconfirmed ? `, ${unconfirmed} branch unconfirmed` : "") + (unwitnessed ? `, ${unwitnessed} without a birth witness (recapture)` : "") +
		(phaseZero ? `, ${phaseZero} scored with r-engine at world phase 0 for lack of a birth witness` : "") + (phase ? `, ${phase} incomplete birth-phase comparisons` : "") + (unavailable ? `, ${unavailable} unavailable references` : "") + `, ${other} other errors`;
}

export function markdown(report) {
	const { totals, engine } = report;
	const largest = report.rows.find(r => r.status === "diverged" && Number.isFinite(r.max?.position));
	const timings = report.rows.filter(r => Number.isFinite(r.perf?.ratio) && !timingFlag(r.perf));
	const heavy = report.rows.filter(r => r.perf?.host?.status === "heavy-load").length;
	const unknown = report.rows.filter(r => r.perf && !r.perf.error && (!r.perf.host || r.perf.host.status === "unrecorded")).length;
	const slowest = timings.reduce((m, r) => !m || r.perf.ratio > m.perf.ratio ? r : m, null);
	const summary = [
		largest && `The largest observed position error among divergent scenes was ${fmt(largest.max.position)} studs in \`${largest.name}\`${largest.timeCoverage === "partial" ? " over the aligned window only" : ""}.`,
		slowest && `Of ${timings.length} comparable single-worker timings, ${timings.filter(r => r.perf.ratio > 1 / 3).length} exceeded one third of Roblox’s time. The highest ratio was ${fmt(slowest.perf.ratio)}× in \`${slowest.name}\`.`,
		heavy && `High host load affected ${heavy} of the timed scenarios.`,
		unknown && `Host conditions were unavailable for ${unknown} of the timed scenarios.`,
	].filter(Boolean).join(" ");
	const out = ["# Physics scoreboard · " + (report.solver ?? "legacy"), "", `${report.rows.length} scenarios on Studio ${report.studio ?? studio} and r-engine (${engine}, binary SHA-256 \`${report.build?.slice(0, 12) ?? "unavailable"}\`). ${scoreSummary(totals, report.rows)}.`, "",
		...(summary ? [summary, ""] : []),
		referenceSummary(report.rows), "",
		bandSummary(report.rows), "",
		...(report.distributions ? distributionMarkdown(report.distributions) : []),
		...(report.regressions ? report.regressions.rows.length
			? [`${report.regressions.rows.length} regressions against the previous board (\`${String(report.regressions.base).slice(0, 12)}\`): a lost match, an earlier first divergence, or a peak position or rotation error that at least doubled and grew by 0.05 stud or 3°.`, "", ...regressionLines(report.regressions.rows).map(line => "- " + line), ""]
			: ["No regressions against the previous board.", ""] : []),
		report.solver === "nextgen" ? "Branch board v3 compares native takes within each role and creation phase. Identical repeats are exact targets. When independent cold takes disagree, the matched schedule supplies the spread. When cold repeats agree and a warm take differs, cold is the exact target. Other disagreements remain unconfirmed." : `${report.rows.filter(r=>r.bitExact).length} scenarios were bit-exact across all aligned physical observations and events. Since 2026-12-02, exact allows eight binary32 ULPs at the larger magnitude, with absolute floors of 1e-6 stud, 1e-6 stud/s, 1e-6 rad/s and 1e-5°. JSON retains maximum ULP differences for every quantity and component. For rotations the ULP scale is the larger rotation angle from identity. Chaotic scenes compare outcomes.`, "",
		"When a free body measures physical time, each take advances by its observed 1/240-second ticks. Older normal-clock takes use their recorded PostSimulation intervals. Verified 60 Hz clocks provide direct samples. Position and velocity use linear interpolation and rotation follows the shortest quaternion arc between samples. Final error and spread end at the last shared point in simulated time. Notes compare at their authored PH checkpoints. Event offsets include the possible firing interval in seconds. JSON gives native durations, interpolation brackets and coverage.", "",
		`${report.solver === "nextgen" ? "Errors are relative to native A when its branch is known." : "Errors are relative to Roblox take 1."} Spread is the largest distance between Roblox takes. The Takes column marks recordings read from the local archive. A dash means no measurement. The time ratio divides single-worker r-engine milliseconds per simulated second by Roblox’s. An r-engine run timed on a reserved core counts when that core stayed quiet. Otherwise, at ${heavyCpuPercent}% host CPU use or above in any measured run, the time column flags the load. A diverged scene can do different work on the two engines.`, "",
		"| Scenario | Status | Matches branch B | Takes | Time alignment | First divergent frame | Aligned max / final position error (studs) | Max rotation error (°) | Max velocity error (studs/s / rad/s) | Roblox position spread (studs) | Events matched / missing / extra | r-engine / Roblox time | Observed Roblox outcomes and recapture |",
		"| --- | --- | --- | ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |"];
	for (const r of report.rows) out.push(r[rowMeta]?.md ?? markdownRow(r));
	return out.join("\n") + "\n";
}

// A row's line in scoreboard.md.
function markdownRow(r) {
	const detail = r.error ?? r.note ? ` (${(r.error ?? r.note).replace(/[\r\n|]/g, " ").slice(0, 120)})` : "";
	const partial = partialMotionSummary(r).replace(/[\r\n|]/g, " ");
	const events = r.events;
	const takes = r.takes == null ? "—" : String(r.takes) + (r.reference?.storage === "local archive" ? " (archive)" : "");
	const sampling = r.sampling ? outcomeCounts(r) + (r.sampling.needsMoreTakes ? ". Needs more takes. `" + r.sampling.command + "`" : "") : "—";
	return `| ${r.name} | ${r.status}${detail}${partial ? " — " + partial : ""} | ${r.matchesBranchB == null ? "—" : r.matchesBranchB ? "yes" : "no"} | ${takes} | ${timeLabel(r) || "—"} | ${r.first?.frame ?? "—"} | ${fmt(r.max?.position)} / ${fmt(r.final?.position)} | ${fmt(r.max?.rotation)} | ${fmt(r.max?.linear)} / ${fmt(r.max?.angular)} | ${fmt(r.spread?.position)} | ${events ? [events.matched, events.missing, events.extra].join(" / ") : "—"} | ${timingFlag(r.perf) ?? fmt(r.perf?.ratio)} | ${sampling} |`;
}

// What the board's summaries need from a row's detail, worked out once from the row as JSON gives it back.
function describeRow(row) {
	return { md: markdownRow(row), grid: JSON.stringify(distributionGrid(row)), index: indexEntry(row) };
}

// The key a row's perf field follows in its JSON (null: none), so a stored row can take a timing in the same place.
function perfAfter(row) {
	let before = null;
	for (const [key, value] of Object.entries(row)) {
		if (key === "perf") return before;
		if (value !== undefined && typeof value !== "function" && typeof value !== "symbol") before = key;
	}
	return before;
}

function explain(r) {
	if (r.birthWitness?.missing) console.log(`WARNING: a take has no birth witness, so r-engine ran at world phase 0 whatever phase Roblox created the scene in${r.error ? " (no verdict)" : " (verdict unreliable)"}. Recapture: ${r.birthWitness.recapture}`);
	if (r.sides) console.log("Alignment: " + timeLabel(r));
	if (r.timeCoverage === "partial") console.log(partialMotionSummary(r));
	for (const [side, data] of Object.entries(r.sides ?? {})) {
		const phase = data.birthPhase;
		if (!phase) continue;
		for (const group of phase.groups) {
			const e = group.effective, clock = (group.result ?? (phase.groups.length === 1 ? data : null))?.clockDivergence;
			const rEngine = group.worldPhase != null && e?.phaseSource === "override"
				? `r-engine world phase ${e.measuredWorldPhase ?? e.worldPhase}, birth ${e.measuredBirthTicks ?? "unmeasured"}, schedule ${e.scheduleConfirmed ? "confirmed" : "unconfirmed"}`
				: `r-engine ${e?.birthTicks ?? "unknown"} (${e?.source ?? "unreported"})`;
			console.log(`${side} birth ${group.ticks}${group.worldPhase != null ? ` (world phase ${group.worldPhase})` : ""}: Studio takes ${group.takes.join(", ")}, ${rEngine}, ${group.result?.status ?? group.status ?? group.reason}.` +
				(clock ? ` r-engine's clock leaves Roblox's at PH${clock.frame}: ${clock.rEngine} ticks, Roblox ${clock.roblox.join("/")}; later frames compare at equal simulated time.` : ""));
		}
		if (phase.unknown.length) console.log(`${side} unclassified takes: ${phase.unknown.map(t => t.take + " (" + t.reason + ")").join(", ")}.`);
	}
	if (r.sampling) console.log("Roblox outcomes: " + outcomeCounts(r));
	if (!r.first) {
		console.log(r.name, r.status, r.error ?? "");
		if (r.error === "incomplete simulated-time coverage") console.log("The shared observations fit. A full motion comparison needs a capture that covers the complete interval.");
		if (r.error === "incomplete birth-phase coverage") console.log("Use an r-engine release that reports physicsClock and select a measured count, or capture a qualified birth witness.");
		return;
	}
	const d = r.first;
	const takeNumber = i => d.nativeTakes?.[i] ?? i + 1;
	console.log(`\n${r.name}, frame ${d.frame} (${d.side}), ${d.label}, ${d.field}`);
	if (d.time) {
		console.log(`${d.time.basis}, ${fmt(d.time.seconds)} s on r-engine`);
		for (const [i, source] of (d.time.robloxSources ?? []).entries()) {
			if (source?.sourceFrames) console.log(`  Roblox ${takeNumber(i)}: PH ${source.sourceFrames.join("–")}, ${source.seconds.map(fmt).join("–")} s, weight ${fmt(source.weight)}`);
			else if (source) console.log(`  Roblox ${takeNumber(i)}: authored PH ${source.ph}, ${source.intervalSeconds?.map(fmt).join("–") ?? "unknown"} s`);
		}
	}
	if (d.outside?.length) console.log("Outside tolerance: " + d.outside.join(", "));
	const headers = ["quantity", "r-engine", ...d.roblox.map((_, i) => "Roblox " + takeNumber(i))];
	console.log(headers.join("\t"));
	if (d.field === "pose and velocities" || d.field === "humanoid") {
		const fields = quantities[d.field === "humanoid" ? "h" : "f"];
		fields.forEach((f,i) => console.log([f, ...[d.rEngine, ...d.roblox].map(v => v?.[i] ?? "absent")].join("\t")));
	} else console.log([d.field, d.rEngine, ...d.roblox].map(v => JSON.stringify(v)).join("\t"));
}

export async function main(argv) {
	const opts = options(argv);
	profileStages(opts["profile-stages"] || process.env.AV_PROFILE_STAGES === "1");
	// (a published board is a copy, so it comes before detaching; a sweep's arms pass --fg --json and never reuse one)
	if (reusePublishedBoard(argv, opts)) return;
	if (await detachRun(argv, opts)) return;
	if (opts.sweep) return sweep(argv, opts);
	if (opts.solver === "both") return pairedBoards(argv, opts);
	useSolver(opts.solver, opts.startup);
	const key = solver.key ?? solver.name;
	useExpected(key);
	command = "node tools/physics/run.mjs" + (opts.solver === "legacy" ? "" : " --solver " + opts.solver);
	if (key !== solver.name) {
		command += " --solver-setting " + solver.startup.setting;
		if (solver.startup.radius != null) command += " --streaming " + solver.startup.radius;
		if (solver.startup.method != null) command += " --stepping " + solver.startup.method;
		if (solver.startup.touchGroups != null) command += " --touches-use-collision-groups " + (solver.startup.touchGroups ? "on" : "off");
		if (solver.startup.fluid != null) command += " --fluid-forces " + solver.startup.fluid;
	}
	const profileRoot = opts.solver === "legacy" ? here : path.join(here, key);
	const boardRoot = opts.solver === "nextgen" ? path.join(profileRoot,"v2") : profileRoot;
	if (opts.out && [here, path.join(here, "nextgen")].some(root => path.resolve(opts.out) === root && root !== boardRoot)) throw new Error("Choose a separate output directory for each solver.");
	const knownFile = path.join(boardRoot, "known.json");
	const readKnown = () => {
		if (fs.existsSync(knownFile)) return read(knownFile);
		const inherited = path.join(profileRoot,"known.json");
		if (opts.solver !== "nextgen" || fs.existsSync(inherited)) return read(inherited);
		return {matched:[], gaps:{}};
	};
	if (key !== solver.name && opts.perf && !opts.names.length) throw new Error("Select the workload for startup-profile timing.");
	if (opts.help) {
		console.log(guide + "\n\nOptions: --takes N, --workers 1..4, --r-engine executable, --out directory, --json file, --ci, --full. Use perf --r-engine-only for local timing, or --capture to retake the full selection.");
		return;
	}
	if (opts.bodies) {
		const { exportBodyFrames } = await import("./body-history.mjs");
		const rows = exportBodyFrames(opts.names[0],opts.body,opts.out);
		for (const row of rows) console.log(row.role+" verified, "+row.selected+" of "+row.parts+" bodies, PH0–"+(row.samples-1)+", SHA-256 "+row.sha256);
		console.log(opts.out ? "Saved "+path.resolve(opts.out) : "Next: add --body name --out body.ndjson to export the samples.");
		return;
	}
	if (opts.perf) console.log(timingLaneNotice());
	const roundTwo = opts.perf && !opts.capture && !opts["r-engine-only"] && opts.solver === "nextgen" && !opts.names.length
		? read(path.join(profileRoot, "timed.json")) : null;
	const requested = roundTwo ? Object.keys(roundTwo) : opts.explain ? [opts.explain] : opts.names;
	let all = null, items;
	if (requested.length && !opts.ci && !(opts.compact && opts.decimal)) {
		items = scenariosDirect(requested);
	}
	if (!items) {
		all = await scenariosAsync();
		items = selected(all, requested);
	}
	if (opts.canary) {
		const known = readKnown(), board = path.join(boardRoot, "scoreboard.json");
		const boardRows = fs.existsSync(board) ? read(board).rows : [];
		// (scenes the solver's board lacks, or scored without truth, have no capture to compare with)
		const taken = new Set(boardRows.filter(r => !/^(missing|stale) truth/.test(r.error ?? "")).map(r => r.name));
		items = canarySelection(items, { matched: new Set([...known.matched, ...boardRows.filter(r => passes(r.status)).map(r => r.name)]),
			gaps: new Set(Object.keys(known.gaps ?? {})), untaken: new Set(taken.size ? items.filter(s => !taken.has(s.name)).map(s => s.name) : []) });
		opts.names = items.map(s => s.name); // (a probe set never writes the project scoreboard)
		opts.canaryStarted = Date.now();
		console.log(`Canary: ${items.length} scenes from ${new Set(items.map(s => s.name.split("/")[0])).size} groups.`);
	}
	// The whole NextGen corpus is checked in for the parity page, and scoring it takes longer than CI's tests. --ci scores
	// the scenes the regression gate guards (known matches and gaps, and the ones the committed board matched); the corpus
	// workflow (.github/workflows/physics-corpus.yml) scores them all and never fails on a score.
	// A startup profile's board (--fluid-forces Experimental, --stepping, --streaming, ...) is its own small corpus: a
	// run that names no scenes scores the scenes with truth in that profile's folder, so new profile scenes join it as
	// their truth lands. A capture still takes the scenes it names.
	const profileBoard = key !== solver.name && !requested.length && !opts.capture;
	if (profileBoard) items = items.filter(s => fs.existsSync(truthPath(s)));
	const gateScope = Boolean(opts.ci && opts.solver === "nextgen" && !requested.length && !profileBoard);
	if (gateScope) {
		const known = readKnown(), board = path.join(boardRoot, "scoreboard.json");
		const matched = fs.existsSync(board) ? read(board).rows.filter(r => passes(r.status) && r.timeCoverage !== "partial").map(r => r.name) : [];
		const guarded = new Set([...known.matched, ...Object.keys(known.gaps ?? {}), ...matched]);
		items = items.filter(s => guarded.has(s.name));
	}
	const scratch = fs.mkdtempSync(path.join(os.tmpdir(), "r-engine-physics-"));
	let keep = false, rowStore = null, boardPool = null;
	try {
		if (opts.restore) {
			const reportDone = compactReport(defaultBoardFile(opts, "restore-"), { full: opts.full, max: 10 });
			try {
				let changed = 0;
				if (opts.solver === "nextgen") {
					for (const s of items) {
						const stored = storeMeasuredClocks(s, cacheDirectory());
						if (stored) { changed++; console.log(`${s.name}: stored the measured step clock of ${stored} take role${stored === 1 ? "" : "s"}.`); }
					}
					console.log(`Stored measured step clocks in ${changed} of ${items.length} fixtures. ${items.length - changed} already decode the same clock without the raw cache.`);
					console.log("Next: " + command + " run"); return;
				}
				for (const s of items) if (restoreStoredCapture(s, cacheDirectory(), opts.takes)) changed++;
				console.log(`Restored ${changed} of ${items.length} recordings from the raw cache. ${items.length - changed} already retained every measured value.`);
				console.log("Next: " + command + " run"); return;
			} finally {
				reportDone();
			}
		}
		if (opts.clock) {
			const manifest = path.join(scratch, "capture.json");
			atomic(manifest, JSON.stringify({ solver: opts.solver, startup: solver.startup, studio, names: [], takes: 0, workers: 1, scratch, timing: false, calibration: true, rEngine: opts.rEngine && path.resolve(opts.rEngine) }));
			throughQueue(manifest, true);
			const evidence = read(path.join(scratch, "clock.json"));
			if (opts.json) atomic(path.resolve(opts.json), JSON.stringify(evidence) + "\n");
			console.log(`Studio ${studio}: ${evidence.clock}, host ${fmt(evidence.idlePercent)}% idle before launch. ${evidence.reason || "Client and server reproduced the normal free-flight substeps."}`);
			for (const [role, r] of Object.entries(evidence.roles ?? {}))
				console.log(`${role}: ${r.fixed}/${r.intervals} fixed intervals, ${r.wrongDisplacement} incorrect displacements at 1/60 s`);
			if (evidence.seed?.comparison) {
				const c = evidence.seed.comparison;
				console.log(`Spinning cube: ${c.distinctTimes} shared flight times, ${c.differences.length} differing states. Host idle: ${fmt(evidence.normalIdlePercent)}% normal, ${fmt(evidence.frameIdlePercent)}% frame clock.`);
			}
			console.log("Next: " + command + " capture");
			return;
		}
		if (opts.compact) {
			const before = bytes();
			for (const s of items) compactCohorts(s);
			const r = opts.decimal ? compactCorpus(all, new Set(items.map(s => s.name))) : compactCorpus(items);
			console.log(`${r.after} repository bytes (previously ${before}). ${r.bundled} full fixtures in the checkout, ${r.archived} full fixtures in the local archive.`);
			console.log("Next: " + command + " run"); return;
		}
		if (opts.capture) {
			// A scene pinned to NextGen's build (studio-version=0.749) has no legacy truth: a named one is refused, and the
			// pending list leaves it out.
			const nextgenOnly = solver.name === "legacy" ? items.filter(s => s.studioSolver === "nextgen") : [];
			if (nextgenOnly.length && requested.length)
				throw new Error(`${nextgenOnly.map(s => s.name).join(", ")}: studio-version=0.749 marks a NextGen-only scene; capture it with --solver nextgen`);
			if (nextgenOnly.length) items = items.filter(s => !nextgenOnly.includes(s));
			// One residue takes the residue path too when there is a raw cache, so its fixture keeps the residues on record.
			const residues = opts.creationResidues ?? (opts.creationResidue != null && opts["solver-trace"] == null && cacheDirectory() ? [opts.creationResidue] : null);
			if (residues) captureResidues(items, { ...opts, creationResidues: residues }, scratch);
			else if (opts.sessions > 1) captureLoopbackSessions(items, opts, scratch);
			else capture(items, opts, scratch);
			console.log("Next: " + command); return;
		}
		const timed = new Set(opts.perf ? timingSelection(items, requested.length > 0) : []);
		// (no r-engine work while an exclusive timing session runs or is next: one line says so)
		boardYield = sessionYield(opts);
		await boardYield?.refresh();
		const rEngine = rEnginePath(opts);
		if (key === solver.name) process.env.R_ENGINE_PHYSICS_SOLVER = solver.name;
		else delete process.env.R_ENGINE_PHYSICS_SOLVER; // Replay the saved Workspace rollout setting.
		if (opts.solver === "nextgen" && !supportsNextgen(rEngine))
			throw new Error("NextGen requires an r-engine executable with --physics-solver nextgen. Check --r-engine.");
		if (opts["r-engine-only"]) {
			const { active, build } = inspectREngineBinary(rEngine, true);
			if (!active) throw new Error("Use --r-engine with a release that supports --physics on and per-frame timing.");
			fs.mkdirSync(path.join(scratch, "empty"));
			const rows = [];
			for (const s of timed) {
				await boardYield?.wait();
				try { rows.push(localPerformance(s, rEngine, scratch, ["--physics", "on"])); }
				catch (error) { rows.push({ name: s.name, sourceHash: s.hash, error: error.message }); }
			}
			const errors = rows.filter(r => r.error);
			const reportDone = compactReport(defaultBoardFile(opts, "perf-"), { full: opts.full });
			try {
				console.log(`${rows.length - errors.length} timed locally with one r-engine worker, ${errors.length} timing errors.`);
				for (const row of errors) console.error(row.name + ": " + row.error);
				const okRows = rows.filter(r => !r.error);
				const formatRow = row => Object.entries(row.bySide).map(([side, data]) => `${row.name} ${side}: ${fmt(data.rEngineMs)} ms per simulated second${atClock(data)} (PH ${row.firstPH}–${row.lastPH}, ${timingFlag(data) ?? "comparable"}).`);
				const fullLines = okRows.flatMap(formatRow);
				const compactLines = topPerfRows(okRows, 5).flatMap(formatRow);
				reportDone.section(fullLines, compactLines);
			} finally {
				reportDone();
			}
			if (opts.json) atomic(path.resolve(opts.json), JSON.stringify({ solver: opts.solver, startup: solver.startup, studio, engine: "physics on", build, rows }) + "\n");
			if (errors.length) process.exitCode = 1;
			return;
		}
		if (roundTwo) {
			for (const s of timed) {
				if (timingSamplesKey(s, readTimingTruth(s)) !== roundTwo[s.name])
					throw new Error(s.name + " no longer matches the recorded round-2 timing window.");
			}
		}
		const supplemental = new Map(roundTwo ? [] : [...timed].map(s => [s, cohortEvidence(s)]));
		for (const [s, evidence] of supplemental) {
			if (evidence && !s.cohorts.length) s.cohorts = evidence.cohorts;
		}
		if (timed.size) {
			const needsTiming = [...timed].filter(s => {
				if ((supplemental.get(s)?.roles[s.context]?.length ?? 0) >= opts.takes) return false;
				try {
					const takes = recordedTimings(s, readTimingTruth(s), cacheDirectory());
					return takes.length < opts.takes || (s.cohorts.length && takes.some(t => Object.values(t).some(v => !v.timing?.series)));
				} catch { return true; }
			});
			if (needsTiming.length && opts.solver === "nextgen") throw new Error("Missing NextGen timing takes for " + needsTiming.map(s => s.name).join(", ") + ". Use capture --perf --solver nextgen to record them.");
			if (needsTiming.length) capture(needsTiming, { ...opts, pending: true }, scratch);
		}
		const writeScoreboard = Boolean(opts.out || ((!opts.perf || opts.solver === "legacy") && opts.birthTicks == null && !opts.ci && !opts.explain && !opts.names.length && !opts.json));
		const needPrevious = Boolean(opts.ci || writeScoreboard || opts.json);
		const { active, build } = inspectREngineBinary(rEngine, needPrevious);
		process.env.R_ENGINE_PHYSICS = "1";
		const extra = active ? ["--physics", "on"] : [];
		fs.mkdirSync(path.join(scratch, "empty"));
		const previousFile = path.join(boardRoot, "scoreboard.json");
		// Rows already scored with this exact executable, scorer, environment and truth (score-cache.mjs) skip r-engine.
		const scoreVersion = solver.name === "nextgen" ? 4 : 2;
		const cacheOff = timed.size ? "--perf" : scoreCacheOff(opts);
		const cacheDir = cacheOff ? null : scoreCacheDirectory();
		// Rows go to the board store (score-pack.mjs) unless it is off (AV_SCORE_PACK=0: one JSON file per row as before).
		const fast = process.env.AV_BOARD_FAST !== "0";
		const pack = cacheDir && !packOff() ? scorePack() : null;
		const usePack = Boolean(cacheDir && !packOff());
		if (pack && process.env.AV_SCORE_CACHE_MIGRATE === "1") {
			const gone = migrateScoreCache(cacheDir);
			if (gone.files) console.log(`Removed ${gone.files} per-row score files (${(gone.bytes / 1e9).toFixed(2)} GB) from ${cacheDir}: rows now go to ${packDirectory()}.`);
		}
		const shared = cacheDir ? runKey({ build: inspectREngineBinary(rEngine, true).build, scoreVersion, birthTicks: opts.birthTicks, scorer: scorerDigest() }) : null;
		const previousRead = needPrevious
			? fsp.readFile(previousFile, "utf8").then(JSON.parse).catch(err => (err.code === "ENOENT" ? null : Promise.reject(err)))
			: Promise.resolve(null);
		const bytesRead = opts.ci ? bytesAsync() : Promise.resolve(null);
		// The scenes go through in chunks, heaviest first: r-engine runs the next chunk while this one replays its birth phases and
		// is scored, and a chunk's traces and decoded truths are dropped once its rows are written. Holding every scene's
		// at once took a full NextGen board to 3.9 GB.
		const weights = new Map(items.map(s => [s, scenarioWeight(s)]));
		const ordered = items.map((s, i) => [s, i]).sort(([a, i], [b, j]) => weights.get(b) - weights.get(a) || i - j).map(([s]) => s);
		const chunks = [];
		// Through the board pool, scenes flow individually under a memory budget so heavy scenes (perf/pile-3000) never
		// pin other scenes' decoded truths and traces in RAM; without the pool, scenes go in 128-scene chunks as before.
		const pool = timed.size || poolOff() ? null : joinPool({ label: "physics board " + opts.solver });
		boardPool = pool;
		boardJobs = pool ? jobQueue(pool, { held: () => boardYield?.held() ?? false }) : null;
		pool?.reportLoad(() => boardJobs?.stats().running ?? 0);
		const timesPack = pool && !packOff() ? scorePack() : null;
		if (pool) { loadJobSeconds(timesPack, solver.key ?? solver.name); fitJobSeconds(items); }
		const ahead = 1;
		// Under --solver both (solver-boards.mjs) the NextGen board lists, for each scene, whether its r-engine runs failed and the
		// messages they gave; the legacy board takes a missing-truth row's messages from there instead of running the scene
		// (it has nothing else to score). Rows whose NextGen runs failed, or all of them if that board ended without its
		// list, run here as before.
		const pairedRead = fast ? process.env.AV_PAIRED_RUNS_READ || null : null;
		const pairedWrite = fast ? process.env.AV_PAIRED_RUNS_WRITE || null : null;
		const pairedEntries = new Map(), deferred = [], deferredKeys = new Map(), regularStarts = [];
		const DEFERRED = [];
		// (a --perf board keeps Pass 1: its rows are timed as well as scored)
		const skipOff = timed.size ? "--perf" : pass1SkipOff();
		const [previous, expectedBytes] = await Promise.all([previousRead, bytesRead]);
		const saved = new Map((previous?.studio === studio && previous?.build === build ? previous?.rows ?? [] : []).map(r => [r.name, storedTiming(r.perf)]));
		rowStore = fast ? rowMemory(describeRow) : rowFile(path.join(scratch, "rows.jsonl"));
		const writeBoard = file => {
			const written = rowStore.write(file, report);
			if (written) writeIndex(file, report, written, report.rows.map(r => ({ entry: r[rowMeta].index, sha256: r[rowMeta].sha256 })));
		};
		let report;
		const rows = rowStore.rows;
		let reused = 0;

		const slimRef = (s, prefetched) => {
			if (!prefetched || timed.has(s) || saved.get(s.name)) return;
			const ref = prefetched.get(s.name);
			if (ref && (ref.buf || ref.archivedBuf)) prefetched.set(s.name, { hash: ref.hash, hashLF: ref.hashLF, missing: ref.missing, archivedFile: ref.archivedFile });
		};
		const sceneMemBytes = (s, entry, ref) => {
			let total = (ref?.buf?.length ?? 0) + (ref?.archivedBuf?.length ?? 0);
			if (entry?.ok && entry.decodedBySide) {
				const seen = new Set();
				for (const takes of Object.values(entry.decodedBySide)) {
					for (const take of takes) {
						if (!take?.items || seen.has(take.items)) continue;
						seen.add(take.items);
						for (const item of take.items.values()) {
							if (item?.data?.byteLength) total += item.data.byteLength;
							else if (item?.rows?.size) total += item.rows.size * 128;
						}
					}
				}
			}
			const bodies = Number(s.name.match(/(\d{3,4})/)?.[1] ?? 4);
			return Math.max(256 * 1024, total * 2 + s.frames * Math.max(4, bodies) * 160);
		};
		const finalizeScene = (s, { cached = null, run = null, replays = null, prepEntry = null, prefetched = null, key = null, tried = null }) => {
			let row, truth = null, scored = false, missing = null, truthless = false;
			// (a row from the board store is added from its stored bytes below; only a timing can change it)
			if (cached) row = usePack ? { perf: undefined } : cached;
			else {
				const messages = [run, ...(replays?.values() ?? [])].flatMap(r => r.messages);
				missing = [...new Set(messages.filter(message => /\bmissing:|is not a valid member of/.test(message)))];
				try {
					if (tried?.error) throw tried.error;
					({ row, truth } = tried ? tried.value : stage("jsCompare", () => score(s, run, prepEntry, prefetched, replays, opts.birthTicks)));
					scored = true;
				}
				catch (err) { row = { name: s.name, context: s.context, tags: [...s.tags], status: "error", error: err.message,
					...(err instanceof ArchiveUnavailable ? { reference: err.reference } : {}) };
					// (a scene without truth and a clean run gives the same row every time: it goes to the board store too)
					truthless = err.message === "missing truth" && prepEntry && !prepEntry.ok && prefetched?.get(s.name)?.missing === true && !run.errors.length && !replays?.size;
				}
				// (holds perf's place among the row's fields, so a cached row writes out the same bytes)
				row.perf = undefined;
			}
			try {
				const previousTiming = saved.get(s.name);
				const evidence = supplemental.get(s) ?? (previousTiming?.coverage === "declared PH windows" ? cohortEvidence(s) : null);
				if (evidence && evidence.roles[s.context].length >= opts.takes) {
					const evidenceKey = digest(JSON.stringify(evidence));
					if (timed.has(s)) row.perf = { ...performanceFromCohorts(s, evidence, rEngine, scratch, extra), key: evidenceKey };
					else if (previousTiming?.key === evidenceKey) row.perf = previousTiming;
				} else if (timed.has(s) || previousTiming) {
					let timingKey = !timed.has(s) && prepEntry?.ok ? prepEntry.timingKey : null;
					if (timingKey === null) {
						truth ??= readPrefetchedTimingTruth(s, prefetched);
						timingKey = timingSamplesKey(s, truth);
					}
					if (timed.has(s)) {
						try { row.perf = { ...timePhysics(s, truth, rEngine, scratch, extra), key: timingKey }; }
						catch (error) { row.perf = { error: error.message, key: timingKey }; }
					}
					else if (previousTiming?.key === timingKey) row.perf = previousTiming;
				}
			} catch (err) { row.perf = { error: err.message }; }
			if (cached) {
				if (row.perf === null) row.perf = undefined;
				if (!usePack) rowStore.add(row);
				else if (row.perf === undefined) rowStore.addStored(cached.frame, cached.meta, cached.fields);
				else {
					const full = JSON.parse(zstdDecompressSync(cached.frame).toString("utf8")), withTiming = {};
					if (cached.perfAfter === null) withTiming.perf = row.perf;
					for (const [k, value] of Object.entries(full)) {
						withTiming[k] = value;
						if (k === cached.perfAfter) withTiming.perf = row.perf;
					}
					rowStore.add(withTiming);
				}
				// (a stored row's runs were clean: rows whose runs failed are never stored)
				if (pairedWrite) pairedEntries.set(s.name, { failed: false, missing: usePack ? cached.fields.missing : cached.missing });
				return;
			}
			if (solver.flagFile && row.status !== "error") {
				const gated = gatedMembers(s.text);
				const identities = gated.length ? [...new Set(readTruth(s).takes.flatMap(t => Object.values(t).map(v => v.identity ?? null)))] : [];
				// Takes from a session at another identity than a game script's may have made a change the game cannot.
				if (identities.some(id => id !== 2)) row = { ...row, status: "error", error: "branch unconfirmed", scoredAs: row.status,
					unconfirmed: { reason: "taken at script identity " + identities.map(id => id ?? "8 (unrecorded)").join(", ") + "; uses " + gated.join(", "), gated } };
			}
			// A take without a birth witness leaves r-engine at world phase 0, whatever phase Roblox created the scene in.
			if (Array.isArray(row.clocks) && row.clocks.some(t => Object.values(t).some(v => !v?.birth))) {
				const recapture = `node tools/physics/run.mjs${solver.name === "legacy" ? "" : " --solver " + solver.name} capture ${s.name}` +
					(s.context === "loopback" ? "" : " --creation-residue 0,1,2,3");
				const birthWitness = { missing: true, rEngineWorldPhase: 0, recapture };
				// Under the NextGen solver the first steps depend on the creation phase: no verdict without the witness.
				row = solver.name === "nextgen" && row.status !== "error"
					? { ...row, status: "error", error: "missing birth witness", scoredAs: row.status, birthWitness }
					: { ...row, birthWitness };
			}
			const ref = prefetched?.get(s.name);
			// fixture: the expected file's hash with LF line endings (board-index.mjs fixtureKey), the same on any checkout
			row = { ...row, missing, source:s.hash, fixture:ref?.hashLF ?? ref?.hash ?? null };
			if (scored && cacheDir && !usePack) stage("cacheWrite", () => writeCachedRow(cacheDir, key, { ...row, perf: null }));
			const added = rowStore.add(row);
			if (pairedWrite) pairedEntries.set(s.name, { failed: [run, ...(replays?.values() ?? [])].some(r => r.errors.length), missing });
			if ((scored || truthless) && pack) stage("cacheWrite", () => putRow(pack, key, row.perf === undefined ? rowStore.stored(added) : rowStore.prepare({ ...row, perf: undefined }), perfAfter(row)));
		};

		if (boardJobs) {
			// Phase 1: check the board store in one read transaction so cached rows decode no truths and launch no workers.
			const workQueue = [];
			if (pack) {
				pack.read(() => {
					for (const s of ordered) {
						const ref = fileRef(pack, s);
						const key = ref ? sceneKey(s, shared, ref) : null;
						const cached = key ? stage("cacheRead", () => getRow(pack, key)) : null;
						if (cached) { reused++; finalizeScene(s, { cached, key }); }
						else workQueue.push(s);
					}
				});
			} else workQueue.push(...ordered);

			// Phase 2: wave-batched prefetch/decode with per-scene memory-bounded finalization. Waves of up to 128 scenes
			// prefetch, decode, and submit their initial r-engine jobs in one tick so the pool packs light jobs into few
			// processes, while each scene scores and frees its own truths and traces as soon as its replays finish so
			// slow tail scenes never pin other scenes' memory.
			const softInFlightBytes = (Number(process.env.AV_BOARD_MEM_MB) || 240) * 1024 * 1024;
			const hardInFlightBytes = softInFlightBytes * 2;
			const maxInFlightScenes = 256;
			const maxWaveScenes = 128;
			let nextIdx = 0, inFlightBytes = 0, buildingWave = false, firstError = null;
			const inFlight = new Set();
			const yieldTick = () => new Promise(resolve => setImmediate(resolve));
			let wake = null;
			const notify = () => { if (wake) { const w = wake; wake = null; w(); } };
			const estInitBytes = s => {
				const bodies = Number(s.name.match(/(\d{3,4})/)?.[1] ?? 4);
				return Math.max(256 * 1024, Math.min(48 * 1024 * 1024, s.frames * Math.max(4, bodies) * 256));
			};
			const replayOne = (s, run, entry) => stage("birthReplays", () => replayBirthPhases([s], [run], new Map([[s.name, entry]]), opts.birthTicks,
				(members, count, observeSteps, worldPhase) => runPhysicsBatchAsync(rEngine, members, scratch, extra, count, observeSteps, worldPhase), Infinity));

			const finishScene = async ({ s, charged, key, entry, scenePrefetch, skipped, runPromise, replaysPromise }) => {
				try {
					let run = runPromise ? (await runPromise)[0] : skippedRun();
					let replays = replaysPromise ? (await replaysPromise).get(s) ?? null : null;
					if (!replaysPromise) replays = (await replayOne(s, run, entry)).get(s) ?? null;
					let tried = null;
					if (skipped) {
						let needLate = [...(replays?.values() ?? [])].some(r => r.errors.length);
						if (!needLate) {
							const state = { needed: false };
							let result;
							try { result = { value: stage("jsCompare", () => score(s, standInRun(state), entry, scenePrefetch, replays, opts.birthTicks)) }; }
							catch (error) { result = { error }; }
							if (state.needed) needLate = true;
							else tried = result;
						}
						if (needLate) {
							run = (await stage("pass1REngine", () => runPhysicsBatchAsync(rEngine, [s], scratch, extra, opts.birthTicks)))[0];
							addStage("pass1Late", 0, 1);
						} else addStage("pass1Skipped", 0, 1);
					}
					// Yield before scoring so completed r-engine packets drain smoothly without event-loop stalls.
					await yieldTick();
					finalizeScene(s, { run, replays, prepEntry: entry, prefetched: scenePrefetch, key, tried });
				} finally {
					inFlightBytes -= charged;
				}
			};

			const track = promise => {
				const tracked = promise.catch(error => { firstError ??= error; }).finally(() => {
					inFlight.delete(tracked);
					pumpWaves();
					notify();
				});
				inFlight.add(tracked);
			};

			const runWave = async wave => {
				let remaining = wave;
				try {
					const prefetched = await stage("prefetch", () => prefetchTruths(wave.map(w => w.s)));
					const active = [];
					for (const item of wave) {
						const { s } = item;
						const ref = prefetched.get(s.name);
						let key = null;
						if (pack) {
							key = sceneKey(s, shared, ref);
							rememberFileRef(pack, s, ref);
						} else if (cacheDir) {
							key = sceneKey(s, shared, ref);
							const cached = stage("cacheRead", () => readCachedRow(cacheDir, key));
							if (cached) {
								reused++;
								finalizeScene(s, { cached, key, prefetched });
								inFlightBytes -= item.charged; item.charged = 0;
								continue;
							}
						}
						if (pairedRead && ref?.missing) {
							deferred.push(s);
							deferredKeys.set(s.name, key);
							inFlightBytes -= item.charged; item.charged = 0;
							continue;
						}
						active.push({ ...item, key, ref });
					}
					remaining = active;
					if (!active.length) return;
					if (skipOff) {
						// Submit every pass1 job of the wave synchronously before awaiting decode so they pack together.
						const pass1Promises = active.map(item => {
							const p = stage("pass1REngine", () => runPhysicsBatchAsync(rEngine, [item.s], scratch, extra, opts.birthTicks));
							p.catch(() => {});
							return p;
						});
						const { prepared } = await stage("truthDecode", () => prepareTruthsAsync(active.map(w => w.s), timed, prefetched));
						for (let i = 0; i < active.length; i++) {
							const item = active[i];
							const entry = prepared.get(item.s.name);
							const actual = sceneMemBytes(item.s, entry, item.ref);
							inFlightBytes += actual - item.charged; item.charged = actual;
							slimRef(item.s, prefetched);
							const scenePrefetch = new Map([[item.s.name, prefetched.get(item.s.name)]]);
							const charged = item.charged;
							item.charged = 0;
							track(finishScene({ s: item.s, charged, key: item.key, entry, scenePrefetch, skipped: false, runPromise: pass1Promises[i], replaysPromise: null }));
						}
					} else {
						const { prepared } = await stage("truthDecode", () => prepareTruthsAsync(active.map(w => w.s), timed, prefetched));
						// Submit every scene's initial r-engine jobs (replays for skipped scenes, pass1 for the rest) in one synchronous loop.
						for (const item of active) {
							const entry = prepared.get(item.s.name);
							const actual = sceneMemBytes(item.s, entry, item.ref);
							inFlightBytes += actual - item.charged; item.charged = actual;
							slimRef(item.s, prefetched);
							const scenePrefetch = new Map([[item.s.name, prefetched.get(item.s.name)]]);
							const skipped = replaysAlone(item.s, entry, opts.birthTicks);
							const runPromise = skipped ? null : stage("pass1REngine", () => runPhysicsBatchAsync(rEngine, [item.s], scratch, extra, opts.birthTicks));
							const replaysPromise = skipped ? replayOne(item.s, skippedRun(), entry) : null;
							runPromise?.catch(() => {});
							replaysPromise?.catch(() => {});
							const charged = item.charged;
							item.charged = 0;
							track(finishScene({ s: item.s, charged, key: item.key, entry, scenePrefetch, skipped, runPromise, replaysPromise }));
						}
					}
				} finally {
					for (const item of remaining) if (item.charged) { inFlightBytes -= item.charged; item.charged = 0; }
					buildingWave = false;
				}
			};

			const shouldStartWave = () => {
				if (buildingWave || firstError || nextIdx >= workQueue.length) return false;
				if (inFlight.size === 0) return true;
				if (inFlight.size >= maxInFlightScenes) return false;
				const qStats = boardJobs.stats();
				const lowQueue = (qStats.running + qStats.queued) < Math.max(24, pool.share() * 3);
				if (inFlight.size <= maxInFlightScenes - 32 && inFlightBytes <= softInFlightBytes * 0.75) return true;
				return lowQueue && inFlightBytes < hardInFlightBytes;
			};

			const pumpWaves = () => {
				if (!shouldStartWave()) return;
				const qStats = boardJobs.stats();
				const lowQueue = (qStats.running + qStats.queued) < Math.max(24, pool.share() * 3);
				const limit = lowQueue ? hardInFlightBytes : softInFlightBytes;
				const wave = [];
				while (nextIdx < workQueue.length && inFlight.size + wave.length < maxInFlightScenes && wave.length < maxWaveScenes) {
					if (wave.length > 0 && inFlightBytes >= limit) break;
					const s = workQueue[nextIdx++];
					const charged = estInitBytes(s);
					inFlightBytes += charged;
					wave.push({ s, charged });
				}
				if (!wave.length) return;
				buildingWave = true;
				track(runWave(wave));
			};

			pumpWaves();
			while (inFlight.size > 0 || (nextIdx < workQueue.length && !firstError)) {
				pumpWaves();
				if (inFlight.size === 0) break;
				await new Promise(resolve => { wake = resolve; });
			}
			if (firstError) throw firstError;

			if (pairedRead && deferred.length) {
				const scenes = deferred;
				const prefetched = await stage("prefetch", () => prefetchTruths(scenes));
				const { prepared } = await stage("truthDecode", () => prepareTruthsAsync(scenes, timed, prefetched));
				boardPool?.leave();
				const known = await pairedRunsFrom(pairedRead);
				const reuse = new Set(scenes.filter(s => known?.get(s.name) && !known.get(s.name).failed && Array.isArray(known.get(s.name).missing)));
				const rest = scenes.filter(s => !reuse.has(s));
				if (rest.length) boardPool?.rejoin();
				const ran = rest.length ? await stage("pass1REngine", () => runPhysicsBatchAsync(rEngine, rest, scratch, extra, opts.birthTicks)) : [];
				const byScene = new Map(rest.map((s, k) => [s, ran[k]]));
				addStage("pass1Reused", 0, reuse.size);
				for (const s of scenes) {
					const run = byScene.get(s) ?? { errors: [], messages: known.get(s.name).missing, chunks: [] };
					finalizeScene(s, { run, replays: null, prepEntry: prepared.get(s.name), prefetched, key: deferredKeys.get(s.name) ?? null });
				}
			}
		} else {
			for (let i = 0; i < ordered.length; i += scoreChunk) chunks.push(ordered.slice(i, i + scoreChunk));
			if (pairedRead) chunks.push(DEFERRED);
			const startDeferred = async () => {
				await Promise.allSettled(regularStarts);
				const scenes = deferred;
				if (!scenes.length) return { chunk: [], work: [], keys: deferredKeys, hits: null, prefetched: new Map(), runs: [], prepared: new Map(), skipped: null, replays: new Map(), deferred: null };
				const prefetched = await stage("prefetch", () => prefetchTruths(scenes));
				const { prepared } = await stage("truthDecode", () => prepareTruthsAsync(scenes, timed, prefetched));
				const known = await pairedRunsFrom(pairedRead);
				const reuse = new Set(scenes.filter(s => known?.get(s.name) && !known.get(s.name).failed && Array.isArray(known.get(s.name).missing)));
				const rest = scenes.filter(s => !reuse.has(s));
				const ran = rest.length ? await stage("pass1REngine", () => runPhysicsBatchAsync(rEngine, rest, scratch, extra, opts.birthTicks)) : [];
				const byScene = new Map(rest.map((s, k) => [s, ran[k]]));
				addStage("pass1Reused", 0, reuse.size);
				const runs = scenes.map(s => byScene.get(s) ?? { errors: [], messages: known.get(s.name).missing, chunks: [] });
				return { chunk: scenes, work: scenes, keys: deferredKeys, hits: null, prefetched, runs, prepared, skipped: null, replays: new Map(), deferred: null };
			};
			const startChunk = chunk => {
				if (chunk === DEFERRED) return startDeferred();
				const start = startRegular(chunk);
				regularStarts.push(start.then(() => {}, () => {}));
				return start;
			};
			const startRegular = async chunk => {
				let prefetched, work = chunk, keys = null, hits = null;
				if (pack) {
					keys = new Map();
					hits = new Map();
					pack.read(() => {
						for (const s of chunk) {
							const ref = fileRef(pack, s);
							const key = ref ? sceneKey(s, shared, ref) : null;
							const row = key ? stage("cacheRead", () => getRow(pack, key)) : null;
							if (row) { hits.set(s.name, row); keys.set(s.name, key); }
						}
					});
					work = chunk.filter(s => !hits.has(s.name));
					prefetched = await stage("prefetch", () => prefetchTruths(work));
					for (const s of work) { keys.set(s.name, sceneKey(s, shared, prefetched.get(s.name))); rememberFileRef(pack, s, prefetched.get(s.name)); }
				} else if (cacheDir) {
					prefetched = await stage("prefetch", () => prefetchTruths(chunk));
					keys = new Map(chunk.map(s => [s.name, sceneKey(s, shared, prefetched.get(s.name))]));
					hits = new Map();
					for (const s of chunk) {
						const row = stage("cacheRead", () => usePack ? getRow(pack, keys.get(s.name)) : readCachedRow(cacheDir, keys.get(s.name)));
						if (row) hits.set(s.name, row);
					}
					work = chunk.filter(s => !hits.has(s.name));
				} else prefetched = await stage("prefetch", () => prefetchTruths(chunk));
				let later = null;
				if (pairedRead) {
					later = new Set(work.filter(s => prefetched.get(s.name)?.missing));
					work = work.filter(s => !later.has(s));
					for (const s of later) { deferred.push(s); deferredKeys.set(s.name, keys?.get(s.name) ?? null); }
				}
				if (skipOff) {
					const [runs, { prepared }] = await Promise.all([stage("pass1REngine", () => runPhysicsBatchAsync(rEngine, work, scratch, extra, opts.birthTicks)), stage("truthDecode", () => prepareTruthsAsync(work, timed, prefetched))]);
					return { chunk, work, keys, hits, prefetched, runs, prepared, skipped: null, deferred: later };
				}
				const { prepared } = await stage("truthDecode", () => prepareTruthsAsync(work, timed, prefetched));
				const skipped = new Set(work.filter(s => replaysAlone(s, prepared.get(s.name), opts.birthTicks)));
				const pass1 = work.filter(s => !skipped.has(s));
				const ran = pass1.length ? await stage("pass1REngine", () => runPhysicsBatchAsync(rEngine, pass1, scratch, extra, opts.birthTicks)) : [];
				const byScene = new Map(pass1.map((s, k) => [s, ran[k]]));
				const runs = work.map(s => byScene.get(s) ?? skippedRun());
				return { chunk, work, keys, hits, prefetched, runs, prepared, skipped, replays: null, deferred: later };
			};
			const pendingChunks = new Map();
			let nextChunk = 0;
			const launch = () => {
				while (nextChunk < chunks.length && pendingChunks.size <= ahead) {
					const c = nextChunk++, start = startChunk(chunks[c]);
					start.catch(() => {});
					pendingChunks.set(c, start.then(ready => ({ c, ready }), error => ({ c, error })));
				}
			};
			for (let n = 0; n < chunks.length; n++) {
				launch();
				const done = await stage("waitNext", () => pendingChunks.get(Math.min(...pendingChunks.keys())));
				pendingChunks.delete(done.c);
				if (done.error) throw done.error;
				const ready = done.ready;
				launch();
				const { work, keys, hits, prefetched, runs, prepared, skipped } = ready;
				reused += hits?.size ?? 0;
				const replays = ready.replays ?? await stage("birthReplays", () => replayBirthPhases(work, runs, prepared, opts.birthTicks,
					(members, count, observeSteps, worldPhase) => runPhysicsBatchAsync(rEngine, members, scratch, extra, count, observeSteps, worldPhase)));
				const workIndex = new Map(work.map((s, j) => [s, j]));
				const trial = new Map();
				if (skipped?.size) {
					const late = [];
					for (const s of skipped) {
						if ([...(replays.get(s)?.values() ?? [])].some(r => r.errors.length)) { late.push(s); continue; }
						const state = { needed: false };
						let result;
						try { result = { value: stage("jsCompare", () => score(s, standInRun(state), prepared.get(s.name), prefetched, replays.get(s), opts.birthTicks)) }; }
						catch (error) { result = { error }; }
						if (state.needed) late.push(s);
						else trial.set(s, result);
					}
					if (late.length) {
						const lateRuns = await stage("pass1REngine", () => runPhysicsBatchAsync(rEngine, late, scratch, extra, opts.birthTicks));
						for (const [k, s] of late.entries()) runs[workIndex.get(s)] = lateRuns[k];
					}
					addStage("pass1Skipped", 0, skipped.size - late.length);
					addStage("pass1Late", 0, late.length);
				}
				for (const s of ready.chunk) {
					if (ready.deferred?.has(s)) continue;
					const cached = hits?.get(s.name);
					if (cached) { finalizeScene(s, { cached, key: keys?.get(s.name) ?? null, prefetched }); continue; }
					const j = workIndex.get(s);
					finalizeScene(s, { run: runs[j], replays: replays.get(s) ?? null, prepEntry: prepared.get(s.name), prefetched, key: keys?.get(s.name) ?? null, tried: trial.get(s) ?? null });
				}
			}
		}
		if (pool) saveJobSeconds(timesPack, solver.key ?? solver.name);
		if (pool) addStage("poolPeakWorkers", 0, boardJobs.stats().peak);
		if (pairedWrite) atomic(pairedWrite, JSON.stringify({ done: true, rows: Object.fromEntries(pairedEntries) }));
		if (reused) console.log(`${reused} of ${items.length} scenes reused their scores from ${usePack ? packDirectory() : cacheDir} (same r-engine, scorer, environment and truth; AV_SCORE_CACHE=0 rescores them).`);
		rows.sort(order);
		const totals = Object.fromEntries(statuses.map(st => [st, rows.filter(r => r.status === st).length]));
		report = { scoreVersion, solver: opts.solver, startup: solver.startup, studio, flagFile: solver.flagFile ?? null, engine: active ? "physics on" : "legacy free flight", build,
			...(roundTwo ? {timingReference: "round-2"} : {}),
			...(opts.birthTicks != null ? { requestedBirthTicks: opts.birthTicks } : {}), ...(gateScope ? { scope: "regression gate" } : {}), totals, rows };
		let priorRows = null;
		if (writeScoreboard || opts.json) {
			let reference = previous?.studio === studio && (previous.scoreVersion ?? 1) === report.scoreVersion ? {source: previous.build, rows: previous.rows} : {};
			if (opts.previous) {
				const prior = read(path.join(opts.previous, "scoreboard.json"));
				if ((prior.scoreVersion ?? 1) !== report.scoreVersion || (prior.solver ?? "legacy") !== opts.solver || prior.studio !== studio || !Array.isArray(prior.rows))
					throw new Error("The previous scoreboard must use the same solver and Studio pin.");
				priorRows = prior.rows;
				reference = {source: prior.build, rows: prior.rows};
				// (a scene can get much worse and stay diverged: regressions.mjs)
				const found = regressions(rows, prior.rows);
				report.regressions = { base: prior.build, thresholds: regressionThresholds, rows: found, notComparable: found.notComparable };
				if (opts.explained) report.regressions.explained = explainedRegressions(report.regressions.rows, fs.readFileSync(path.resolve(opts.explained), "utf8"));
			} else if (opts.solver === "legacy") reference = latestDiagnostic();
			report.distributions = scoreDistributions(rows, reference);
		}
		// (the run's scratch folder goes when it ends: without --out the report waits in the temp folder for a day)
		const reportDone = compactReport(defaultBoardFile(opts), { full: opts.full || Boolean(opts.explain) });
		try {
		const movers = reportDone.active && priorRows ? boardMovers(rows, priorRows, report.regressions?.rows ?? []) : null;
		if (report.regressions?.rows.length) {
			const lines = regressionLines(report.regressions.rows);
			if (movers) {
				const ranked = regressionLines(movers.regressions);
				const top = ranked.slice(0, 5);
				reportDone.section(
					[`${lines.length} regression${lines.length === 1 ? "" : "s"} against the previous board:`, ...lines.map(l => "  " + l)],
					[`${lines.length} regression${lines.length === 1 ? "" : "s"} against the previous board${ranked.length > 5 ? " (top 5)" : ""}:`, ...top.map(l => "  " + l)],
				);
			} else {
				console.log(`${lines.length} regression${lines.length === 1 ? "" : "s"} against the previous board:\n  ${lines.slice(0, 20).join("\n  ")}${lines.length > 20 ? `\n  and ${lines.length - 20} more (scoreboard.json regressions)` : ""}`);
			}
		} else if (report.regressions) console.log("No regressions against the previous board.");
		if (movers?.improvements.length) {
			const impLines = regressionLines(movers.improvements);
			const topImp = impLines.slice(0, 5);
			reportDone.section(
				[`${impLines.length} improvement${impLines.length === 1 ? "" : "s"} against the previous board:`, ...impLines.map(l => "  " + l)],
				[`${impLines.length} improvement${impLines.length === 1 ? "" : "s"} against the previous board${impLines.length > 5 ? " (top 5)" : ""}:`, ...topImp.map(l => "  " + l)],
			);
		}
		// A gate fails on a regression the package has not explained (--explained <file>, one "scene" or "scene: kind" per line).
		const unexplained = (report.regressions?.rows ?? []).filter(r => !report.regressions.explained?.includes(r.name + ": " + r.kind));
		if (unexplained.length) {
			console.error(`${unexplained.length} unexplained regression${unexplained.length === 1 ? "" : "s"}; list each scene, or "scene: kind", in a file passed with --explained.`);
			process.exitCode = 1;
		}
		const worst = rows.find(r => r.status === "diverged") ?? rows[0];
		const timedRows = rows.filter(r => r.perf && !r.perf.error);
		if (opts.perf && requested.length && timedRows.length) {
			const slowest = timedRows.filter(r => Number.isFinite(r.perf.ratio)).sort((a,b) => b.perf.ratio - a.perf.ratio)[0];
			const flagged = timedRows.filter(r => timingFlag(r.perf)).length;
			console.log(`${timedRows.length} timed with one r-engine worker, ${flagged} flagged, ${rows.length - timedRows.length} timing errors.${slowest ? " Highest comparable rEngine/Roblox ratio " + fmt(slowest.perf.ratio) + "× in " + slowest.name + "." : ""}`);
		} else {
			const unwitnessed = rows.filter(r => r.birthWitness?.missing);
			if (unwitnessed.length) console.error(`WARNING: ${unwitnessed.length} scenario${unwitnessed.length === 1 ? " has" : "s have"} takes without a birth witness; r-engine ran them at world phase 0. Recapture, e.g. ${unwitnessed.slice(0, 3).map(r => r.birthWitness.recapture).join(" ; ")}`);
			console.log(`${rows.length} scenarios: ${scoreSummary(totals, rows)}. Worst: ${worst?.name ?? "none"}${worst?.error ? " — " + worst.error : worst?.first ? " at frame " + worst.first.frame + ", max " + fmt(worst.max.position) + " studs" + (worst.timeCoverage === "partial" ? " over the aligned window only" : "") : ""}.`);
		}
		if (worst?.timeCoverage === "partial" && !opts.explain) console.log(partialMotionSummary(worst));
		console.log(referenceSummary(rows));
		if (opts.canary) console.log(`Canary scored ${rows.length} scenes in ${((Date.now() - opts.canaryStarted) / 1000).toFixed(1)} s.`);
		console.log(bandSummary(rows));
		if (opts.explain) explain(rows[0]);
		if (opts.json) stage("jsonWrite", () => writeBoard(path.resolve(opts.json)));
		const incompleteProject = writeScoreboard && path.resolve(opts.out || boardRoot) === boardRoot && rows.some(r => r.reference?.coverage === "unavailable");
		if (incompleteProject) console.error("The project scoreboard requires every archived reference. Use --out <directory> to save this checkout’s coverage.");
		if (!incompleteProject && writeScoreboard) {
			const out = path.resolve(opts.out || boardRoot);
			if (out === boardRoot && (!opts.perf || opts.solver === "legacy") && !opts.names.length && !opts.explain && !opts.ci) {
				const file = knownFile, existing = readKnown();
				const next = updateKnown(existing, previous, rows);
				const protectedSet = new Set(next.matched);
				for (const s of items) if (protectedSet.has(s.name)) protectFixture(s);
				if (JSON.stringify(next) !== JSON.stringify(existing)) atomic(file, JSON.stringify(next, null, 2) + "\n");
			}
			stage("jsonWrite", () => { atomic(path.join(out, "scoreboard.md"), markdown(report)); writeBoard(path.join(out, "scoreboard.json")); });
		}
		const timingErrors = rows.filter(r => r.perf?.error);
		if (opts.perf) {
			const perfRows = rows.filter(r => r.perf);
			for (const r of perfRows) if (r.perf.error) console.error(`${r.name} timing failed: ${r.perf.error}`);
			const okPerf = perfRows.filter(r => !r.perf.error);
			const formatPerf = (r, withCohorts) => [
				`${r.name}: ${timingFlag(r.perf) ?? fmt(r.perf.ratio) + "× Roblox"} (${fmt(r.perf.rEngineMs)} / ${fmt(r.perf.robloxMs)} ms per simulated second${atClock(r.perf)})${r.perf.coverage ? " across " + r.perf.coverage : ""}${r.perf.reason ? " — " + r.perf.reason : ""}`,
				...(withCohorts ? Object.entries(r.perf.bySide).flatMap(([side, data]) => (data.cohorts ?? []).map(c =>
					`  ${side} ${r.perf.unit ? r.perf.unit + "=" : ""}${c.label}, PH ${c.first}–${c.last}: ${timingFlag(c) ?? fmt(c.ratio) + "×"} (${fmt(c.rEngineMs)} / ${fmt(c.robloxMs)} ms/s)`)) : []),
			];
			const fullPerf = okPerf.flatMap(r => formatPerf(r, true));
			const compactPerf = topPerfRows(okPerf, 5).flatMap(r => formatPerf(r, false));
			reportDone.section(fullPerf, compactPerf);
		}
		if (profiling()) console.log(stageLine());
		if (!argv.length) console.log("\n" + guide);
		if (opts.ci) {
			const known = readKnown();
			const previouslyMatched = new Set((previous?.rows ?? []).filter(r => passes(r.status) && r.timeCoverage !== "partial").map(r => r.name));
			const missing = [...new Set([...known.matched, ...Object.keys(known.gaps), ...previouslyMatched])].filter(name => !all.some(s => s.name === name));
			const failed = rows.filter(r => regression(r, known, active, previouslyMatched.has(r.name)));
			const totalBytes = expectedBytes ?? bytes();
			if (failed.length || missing.length || totalBytes > budget) throw new Error(`physics regression: ${[...failed.map(r => r.name), ...missing].join(", ")} (truth ${totalBytes} bytes)`);
		} else if (rows.some(r => r.status === "error" && !(opts.perf && (r.error === "missing truth" || r.reference?.coverage === "unavailable") && measuredTiming(r.perf))) || (opts.perf && timingErrors.length)) process.exitCode = 1;
		if (!opts.ci && worst) {
			const missing = rows.find(r => /^(missing|stale) truth/.test(r.error ?? "") && !(opts.perf && measuredTiming(r.perf)));
			const unclocked = rows.find(r => r.error === "incomplete simulated-time coverage" && Object.values(r.sides).some(v => v.alignment.takes.some(t => t.source === "unavailable")));
			const next = missing ? " capture " + missing.name : timingErrors.length ? " perf " + timingErrors[0].name : unclocked ? " capture " + unclocked.name + " --takes 2" : worst.first && !opts.explain ? " explain " + worst.name : " run";
			console.log("Next: " + (opts.explain && rows[0].sampling?.needsMoreTakes ? rows[0].sampling.command : command + next));
		}
		} finally {
			reportDone();
		}
	} catch (error) {
		if (opts.capture || opts.clock || (opts.perf && fs.existsSync(path.join(scratch, "capture.json")))) {
			keep = true;
			throw new Error(`${error.message}\nCapture diagnostics: ${scratch}`);
		}
		throw error;
	} finally {
		rowStore?.close();
		flushPack();
		boardPool?.leave();
		boardJobs = null;
		boardYield = null;
		// mkdtemp above created this folder solely for this invocation.
		if (!keep && path.dirname(fs.realpathSync(scratch)) === fs.realpathSync(os.tmpdir())) fs.rmSync(scratch, { recursive: true, force: true, maxRetries: 5, retryDelay: 100 });
	}
}

// One scene replayed exactly as the scored board replays it: Pass 1, then each birth-phase cohort replayBirthPhases
// replays (schedule, witness, frame clock). For tools that compare executables (land-check.mjs). Call useSolver and
// useExpected first. -> { s, entry (decodedBySide, clocks), cohorts: [{ side, cohort, run }], pass1 }; a cohort that
// needs no replay of its own is scored from Pass 1, so its run is Pass 1's. A scene without birth cohorts gives one
// entry per side with cohort null.
export async function sceneReplays(rEngine, name, scratch) {
	const [s] = scenariosDirect([name]);
	if (!s) throw new Error(`no scenario ${name}`);
	fs.mkdirSync(path.join(scratch, "empty"), { recursive: true });
	process.env.R_ENGINE_PHYSICS = "1";
	const extra = ["--physics", "on"];
	const [runs, { prepared }] = await Promise.all([runPhysicsBatchAsync(rEngine, [s], scratch, extra, null), prepareTruthsAsync([s], new Set())]);
	const entry = prepared.get(s.name);
	if (!entry?.ok) throw entry?.error ?? new Error("missing truth");
	const replays = (await replayBirthPhases([s], runs, prepared, null,
		(members, count, observeSteps, worldPhase) => runPhysicsBatchAsync(rEngine, members, scratch, extra, count, observeSteps, worldPhase))).get(s) ?? new Map();
	const cohorts = [];
	for (const side of s.context === "loopback" ? ["server", "client"] : [s.context]) {
		const clocks = entry.clocks.map(t => t[side]);
		const groups = clocks.some(c => c?.birth) ? [...phaseGroups(clocks).cohorts.values()] : [];
		if (!groups.length) cohorts.push({ side, cohort: null, run: runs[0] });
		for (const cohort of groups) cohorts.push({ side, cohort, run: replays.get(cohort.key) ?? runs[0] });
	}
	return { s, entry, cohorts, pass1: runs[0] };
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
	const args = process.argv.slice(2);
	try { await main(args); } catch (error) {
		console.error(error.message);
		if (!args.length) console.error("\n" + guide);
		process.exitCode = 1;
	}
}
