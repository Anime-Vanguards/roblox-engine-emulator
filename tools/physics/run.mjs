#!/usr/bin/env node
import fs from "node:fs";
import fsp from "node:fs/promises";
import os from "node:os";
import path from "node:path";
import { spawn, spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";
import { runBatch } from "../parity/run.mjs";
import { here, scenarios, scenariosAsync, scenariosDirect, reeRun, studio, digest } from "./scenario.mjs";
import { attestedSession, throughQueue } from "./capture.mjs";
import { atomic, budget, bytes, bytesAsync, cacheDirectory, compactCorpus, decode, keepAcceptedTakes, prefetchTruths, protectFixture, readPrefetchedTimingTruth, readPrefetchedTruth, readTimingTruth, readTruth, recordedTimings, referenceLocation, restoreCapture, restoreStoredCapture, resumeTakes, saveCaptures, timingTakes } from "./truth.mjs";
import { ArchiveUnavailable } from "./archive.mjs";
import { parseTrace, compare, quantities } from "./trace.mjs";
import { localPerformance, performance as timePhysics, performanceFromCohorts } from "./performance.mjs";
import { heavyCpuPercent, storedTiming, timingFlag } from "./timing-host.mjs";
import { cohortEvidence, compactCohorts, importCohorts } from "./cohorts.mjs";

const statuses = ["error", "diverged", "within-spread", "exact"];
const passes = status => ["exact", "within-spread"].includes(status);
const read = f => JSON.parse(fs.readFileSync(f, "utf8"));
const measuredTiming = perf => Number.isFinite(perf?.observedRatio ?? perf?.ratio);
const fmt = n => Number.isFinite(n) ? String(+n.toPrecision(4)) : "—";
const command = "node tools/physics/run.mjs";
const guide = [
	`${command} run                    Score all captured scenarios`,
	`${command} capture                Capture missing or stale scenarios twice`,
	`${command} explain group/name     Print the first difference side by side`,
	`${command} perf                   Time the performance scenarios`,
].join("\n");

function options(argv) {
	const opts = { names: [], takes: 2, workers: 4 };
	const verb = argv[0];
	if (["capture", "run", "score", "explain", "perf", "clock", "compact", "restore", "help"].includes(verb)) {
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
		const key = arg.slice(2);
		if (["perf", "capture", "ci", "pending", "help", "decimal", "ree-only", "birth-witness"].includes(key)) opts[key] = true;
		else if (["takes", "workers", "ree", "json", "explain", "out", "resume", "import-timing"].includes(key) && argv[i + 1] && !argv[i + 1].startsWith("--")) opts[key] = argv[++i];
		else throw new Error(`Invalid or incomplete option ${arg}. Run ${command} help for the accepted options.`);
	}
	for (const [key, min, max] of [["takes", 2, 100], ["workers", 1, 4]]) {
		opts[key] = Number(opts[key]);
		if (!Number.isSafeInteger(opts[key]) || opts[key] < min || opts[key] > max) throw new Error(`--${key} must be ${min} through ${max}`);
	}
	if (opts.pending && !opts.capture) throw new Error("--pending requires --capture");
	if (opts["birth-witness"] && (!opts.capture || opts.perf || opts.clock || opts["import-timing"]))
		throw new Error("Use capture --birth-witness group/name for an instrumented motion recording.");
	if (opts["ree-only"] && (!opts.perf || opts.capture || opts.clock || opts.restore || opts.compact || opts.ci || opts.explain || opts.out))
		throw new Error("Use perf --ree-only [group/name] with --json file to save the local PH timings.");
	if (opts.restore && !opts.names.length) throw new Error("Choose the recordings to restore, e.g. node tools/physics/run.mjs restore seed/spinning-cube");
	if (opts.decimal && (!opts.compact || !opts.names.length)) throw new Error("Use compact --decimal with the names of the fixtures to store as readable decimal JSON");
	if (opts.resume && !opts.capture) throw new Error("Use capture --resume with the retained capture diagnostics directory");
	if (opts["import-timing"] && (!opts.capture || opts.names.length !== 1)) throw new Error("Use capture <scenario> --import-timing <recording manifest>");
	if (verb === "capture" && !opts.names.length && !opts.resume) opts.pending = true;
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

function capture(items, opts, scratch) {
	if (opts["import-timing"]) {
		if (items.length !== 1) throw new Error("Select the single scenario measured by the recording manifest");
		const e = importCohorts(items[0], opts["import-timing"]);
		console.log(`${items[0].name}: retained ${e.cohorts.length} cohort windows from ${Object.values(e.roles).reduce((n, ts) => n + ts.length, 0)} native takes.`);
		return;
	}
	const cache = cacheDirectory();
	if (opts.perf) items = timingSelection(items, opts.names.length > 0);
	const mode = opts.perf ? "timing" : "trace";
	if (opts.resume) {
		if (!cache) throw new Error("Set REE_PHYSICS_TRUTH_CACHE to a writable directory to recover individual takes");
		const folder = path.resolve(opts.resume), native = attestedSession(folder, undefined, undefined, true);
		const manifest = read(path.join(folder, "capture.json")), errorFile = path.join(folder, "capture-errors.json");
		const errors = fs.existsSync(errorFile) ? read(errorFile) : null;
		items = items.filter(s => manifest.names.includes(s.name) && (!errors || Object.hasOwn(errors, s.name)));
		for (const s of items) keepAcceptedTakes(s, folder, manifest.takes, cache, mode, native.sessionId, true);
	}
	let restored = 0;
	if (opts.pending) items = items.filter(s => {
		try {
			const truth = opts.perf ? readTimingTruth(s) : readTruth(s, true);
			const takes = opts.perf ? recordedTimings(s, truth, cache) : truth.takes;
			const hasBirth = !opts["birth-witness"] || takes.every(t => Object.values(t).every(v => v.birth?.sessionId && v.birth.witness.sampleFormat===2 && v.creation && v.stepClock));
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
		const n = resumeTakes(s, scratch, opts.takes, cache, mode, opts["birth-witness"]);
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
	atomic(manifest, JSON.stringify({ names: items.map(s => s.name), takes: opts.takes, resumed, workers: opts.workers, scratch, timing: Boolean(opts.perf), birthWitness: Boolean(opts["birth-witness"]), ree: opts.ree && path.resolve(opts.ree) }));
	throughQueue(manifest, Boolean(opts.perf));
	const problems = read(path.join(scratch, "capture-errors.json"));
	for (const s of items) {
		if (problems[s.name]) continue;
		try { saveCaptures(s, scratch, opts.takes, cache); }
		catch (err) { problems[s.name] = err.message; }
	}
	if (Object.keys(problems).length) throw new Error(Object.entries(problems).map(([name, error]) => name + ": " + error).join("\n"));
	console.log(`${items.length} scenarios, ${opts.takes} takes each, ${bytes()} bytes of truth`);
}

const SUMMARY_EXITS = [0, 1, 126];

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
	for (const entry of summary.output || []) {
		if (entry.kind === "print" && entry.message !== "@done") {
			chunks.push(String(entry.message));
		} else if (entry.kind !== "print") {
			const msg = String(entry.message);
			const nl = msg.indexOf("\n");
			messages.push(`${entry.side ? `${entry.side} ` : ""}${entry.kind}: ${nl < 0 ? msg : msg.slice(0, nl)}`);
		}
	}
	if (!summary.done) errors.push(`the probe did not finish (status ${summary.status}${summary.failure ? `: ${summary.failure}` : ""})`);
	return { chunks, messages, errors };
}

// Run all physics scenarios asynchronously through `ree run --batch -` in LPT order so
// heavy scenarios start immediately and Node can prefetch truth/archive files in parallel.
// Any job that does not complete cleanly in the batch falls back to `runBatch` (one-shot).
async function runPhysicsBatchAsync(ree, items, scratch, extra) {
	if (!items.length) return [];
	const runSpecs = items.map(s => reeRun(s, scratch, extra));
	const orderedIndices = items.map((_, idx) => idx);
	if (items.length > 1) {
		const weights = items.map(scenarioWeight);
		orderedIndices.sort((a, b) => weights[b] - weights[a] || a - b);
	}
	const resultsByIdx = new Array(items.length).fill(null);
	const fromEnvironment = Number(process.env.REE_MAX_WALL_SECONDS?.trim() || NaN);
	const envTimeoutMs = Number(process.env.REE_BATCH_TIMEOUT_MS?.trim() || NaN);
	const chunkSize = 1024;
	for (let start = 0; start < orderedIndices.length; start += chunkSize) {
		const slice = orderedIndices.slice(start, start + chunkSize);
		const workers = slice.length === 1 ? 1 : Math.max(1, Math.min(8, os.availableParallelism(), slice.length));
		let maxCapSeconds = 0;
		const jobs = slice.map(idx => {
			const run = runSpecs[idx];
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
		// Avoid nested Rayon oversubscription when running multiple scenarios concurrently in one batch process.
		const batchEnv = workers > 1 && !process.env.RAYON_NUM_THREADS
			? { ...process.env, RAYON_NUM_THREADS: "1" }
			: process.env;
		const batchOut = await new Promise(resolve => {
			const child = spawn(ree, ["run", "--batch", "-"], {
				env: batchEnv,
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
						if (Number.isSafeInteger(idx) && idx >= 0 && idx < items.length) {
							resultsByIdx[idx] = readPhysicsSummary(entry.summary);
						}
					}
				}
			} catch {}
		}
	}
	const missingIndices = [];
	for (let i = 0; i < items.length; i++) if (!resultsByIdx[i]) missingIndices.push(i);
	if (missingIndices.length) {
		const fallback = runBatch(ree, missingIndices.map(i => runSpecs[i]));
		for (let k = 0; k < missingIndices.length; k++) resultsByIdx[missingIndices[k]] = fallback[k];
	}
	return resultsByIdx;
}

function timingSamplesKey(s, truth) {
	const samples = timingTakes(truth).map(t => Object.fromEntries(Object.entries(t).map(([side, { timing }]) => {
		const { series, observations, ...total } = timing;
		return [side, { timing: s.cohorts.length ? timing : total }];
	})));
	return digest(JSON.stringify([truth.studio, truth.scenarioHash, truth.preludeHash, samples]));
}

// Prefetch, decompress, and pre-decode expected/archived truths into dense Float64Array takes
// while `ree` executes asynchronously in its child process, yielding periodically so stdout drains.
async function prepareTruthsAsync(items, keepFullTruthSet) {
	const prefetched = await prefetchTruths(items);
	const prepared = new Map();
	const yieldTick = () => new Promise(resolve => setImmediate(resolve));
	for (let j = 0; j < items.length; j++) {
		if (j > 0 && (j & 7) === 0) await yieldTick();
		const s = items[j];
		try {
			const truth = readPrefetchedTruth(s, prefetched);
			const sides = s.context === "loopback" ? ["server", "client"] : [s.context];
			const decodedBySide = {};
			for (const side of sides) decodedBySide[side] = decode(s, truth, side);
			const clocks = truth.takes.map(t => Object.fromEntries(Object.entries(t).map(([side, v]) => [side, {
				clock: v.clock ?? "normal", role: v.role ?? side, ...(v.clockReason ? { reason: v.clockReason } : {}),
			}])));
			const keepFull = keepFullTruthSet.has(s);
			const timingKey = !keepFull && timingTakes(truth).length ? timingSamplesKey(s, truth) : null;
			prepared.set(s.name, {
				ok: true,
				decodedBySide,
				takesCount: truth.takes.length,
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

function score(s, ran, preparedEntry, prefetched) {
	if (ran.errors.length) throw new Error([...ran.errors, ...ran.messages.filter(m => /error/i.test(m)).slice(0, 3)].join("\n"));
	let decodedBySide, takesCount, clocks, reference, truth = null;
	if (preparedEntry) {
		if (!preparedEntry.ok) throw preparedEntry.error;
		({ decodedBySide, takesCount, clocks, reference, truth } = preparedEntry);
	} else {
		truth = readPrefetchedTruth(s, prefetched);
		decodedBySide = {};
		for (const side of s.context === "loopback" ? ["server", "client"] : [s.context]) decodedBySide[side] = decode(s, truth, side);
		takesCount = truth.takes.length;
		clocks = truth.takes.map(t => Object.fromEntries(Object.entries(t).map(([side, v]) => [side, {
			clock: v.clock ?? "normal", role: v.role ?? side, ...(v.clockReason ? { reason: v.clockReason } : {}),
		}])));
		reference = referenceLocation(truth);
	}
	const sides = {};
	const sourceChunks = ran.chunks ?? ran.lines;
	for (const side of s.context === "loopback" ? ["server", "client"] : [s.context]) {
		const actual = parseTrace(sourceChunks, s.frames, 1, s.context === "loopback" ? side + "> " : null);
		sides[side] = compare(s, actual, decodedBySide[side]);
	}
	const results = Object.values(sides);
	const status = results.some(r => r.status === "diverged") ? "diverged" : statuses.find(st => results.some(r => r.status === st));
	const first = Object.entries(sides).filter(([, r]) => r.first).map(([side, r]) => ({ side, ...r.first })).sort((a,b) => a.frame - b.frame)[0] ?? null;
	const aggregate = field => Object.fromEntries(Object.keys(results[0][field]).map(k => {
		const values = results.map(r => r[field][k]).filter(Number.isFinite);
		return [k, values.length ? Math.max(...values) : null];
	}));
	const events = Object.fromEntries(["matched", "missing", "extra"].map(k => [k, results.reduce((sum,r) => sum + r.events[k], 0)]));
	const distributions = results.map(r => r.outcomeDistribution).filter(Boolean);
	const target = Math.max(takesCount, ...distributions.map(d => d.targetTakes));
	return { row: { name: s.name, context: s.context, frames: s.frames, tags: [...s.tags], takes: takesCount, clocks, reference,
		timeCoverage: results.every(r => r.alignment.coverage === "full") ? "full" : "partial",
		...(status === "error" ? { error: "incomplete simulated-time coverage" } : {}),
		...(distributions.length ? { sampling: { needsMoreTakes: distributions.some(d => d.needsMoreTakes), targetTakes: target,
			command: `${command} capture ${s.name} --takes ${target}` } } : {}),
		status, first, max: aggregate("max"), final: aggregate("final"), spread: aggregate("spread"), events, sides }, truth };
}

// Stat-keyed cache for ree executable SHA-256 and --physics switch detection so repeated
// `run`/`explain` calls skip re-hashing the ~50 MB binary and spawning a probe process.
function inspectReeBinary(ree, needDigest) {
	const cacheFile = path.join(os.tmpdir(), "ree-physics-bin-cache.json");
	let st;
	try { st = fs.statSync(ree); } catch (error) {
		throw new Error(`Build ree with cargo build --release, or pass --ree <executable> (${error.code})`);
	}
	const key = `${ree}|${st.size}|${Math.trunc(st.mtimeMs)}`;
	let cache = {};
	try { cache = read(cacheFile) || {}; } catch {}
	const hit = cache[key];
	if (hit && typeof hit.active === "boolean" && (!needDigest || typeof hit.build === "string")) {
		return { active: hit.active, build: needDigest ? hit.build : null };
	}
	const probe = spawnSync(ree, ["run", "--physics", "detect"], { encoding: "utf8", windowsHide: true });
	if (probe.error) throw new Error(`Build ree with cargo build --release, or pass --ree <executable> (${probe.error.code})`);
	const diagnostic = probe.stdout + probe.stderr;
	const active = /--physics[^\n]*\bon\b[^\n]*\boff\b/i.test(diagnostic);
	if (!active && !/(--harness.*required|unknown.*--physics)/i.test(diagnostic)) throw new Error("Cannot identify the ree physics switch: " + diagnostic.trim());
	const build = needDigest ? (hit?.build ?? digest(fs.readFileSync(ree))) : (hit?.build ?? null);
	try {
		const entries = Object.entries(cache).slice(-16);
		const next = Object.fromEntries(entries);
		next[key] = { active, ...(build ? { build } : {}) };
		atomic(cacheFile, JSON.stringify(next));
	} catch {}
	return { active, build: needDigest ? build : null };
}

export function regression(row, known, active, previouslyMatched = false) {
	if (known.matched.includes(row.name) || previouslyMatched) return !passes(row.status) || row.timeCoverage === "partial" || Boolean(row.reference && row.reference.coverage !== "full");
	if (row.error === "incomplete simulated-time coverage") return false;
	if (row.reference?.coverage === "unavailable") return false;
	if (Object.hasOwn(known.gaps, row.name)) return row.status === "error";
	return active && row.status === "error" && row.error !== "missing truth";
}

export function updateKnown(known, previous, rows) {
	const matched = new Set(known.matched);
	for (const r of [...(previous?.rows ?? []), ...rows]) if (passes(r.status) && r.timeCoverage !== "partial" && (!r.reference || r.reference.coverage === "full")) matched.add(r.name);
	const gaps = { ...known.gaps };
	for (const r of rows) {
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
	return `Used ${n("repository","full")} full references from the repository and ${n("local archive","full")} from the local archive. ${n("local archive","unavailable")} archive objects unavailable.`;
}

function timeLabel(row) {
	return Object.entries(row.sides ?? {}).map(([side, result]) => {
		const a = result.alignment;
		if (!a) return "frame index";
		const coverage = a.coverage === "partial" ? `, partial (PH${a.lastGridFrame}/${a.requestedFrames})` : "";
		return (row.context === "loopback" ? side + " " : "") + a.method + coverage;
	}).join(" / ");
}

function scoreSummary(totals, rows) {
	const missing = rows.filter(r => r.error === "missing truth").length;
	const partial = rows.filter(r => r.error === "incomplete simulated-time coverage").length;
	const unavailable = rows.filter(r => r.reference?.coverage === "unavailable").length;
	const other = totals.error - missing - partial - unavailable;
	return `${totals.exact} exact, ${totals["within-spread"]} within spread, ${totals.diverged} diverged, ${missing} missing capture${missing === 1 ? "" : "s"}, ${partial} incomplete time comparison${partial === 1 ? "" : "s"}` +
		(unavailable ? `, ${unavailable} unavailable references` : "") + `, ${other} other errors`;
}

export function markdown(report) {
	const { totals, engine } = report;
	const largest = report.rows.find(r => r.status === "diverged" && Number.isFinite(r.max?.position));
	const timings = report.rows.filter(r => Number.isFinite(r.perf?.ratio) && !timingFlag(r.perf));
	const heavy = report.rows.filter(r => r.perf?.host?.status === "heavy-load").length;
	const unknown = report.rows.filter(r => r.perf && !r.perf.error && (!r.perf.host || r.perf.host.status === "unrecorded")).length;
	const slowest = timings.reduce((m, r) => !m || r.perf.ratio > m.perf.ratio ? r : m, null);
	const summary = [
		largest && `The largest position error among divergent scenes was ${fmt(largest.max.position)} studs in \`${largest.name}\`.`,
		slowest && `Of ${timings.length} comparable single-worker timings, ${timings.filter(r => r.perf.ratio > 1 / 3).length} exceeded one third of Roblox’s time. The highest ratio was ${fmt(slowest.perf.ratio)}× in \`${slowest.name}\`.`,
		heavy && `High host load affected ${heavy} of the timed scenarios.`,
		unknown && `Host conditions were unavailable for ${unknown} of the timed scenarios.`,
	].filter(Boolean).join(" ");
	const out = ["# Physics scoreboard", "", `${report.rows.length} scenarios on Studio ${studio} and ree (${engine}, binary SHA-256 \`${report.build?.slice(0, 12) ?? "unavailable"}\`). ${scoreSummary(totals, report.rows)}.`, "",
		...(summary ? [summary, ""] : []),
		referenceSummary(report.rows), "",
		"Each normal-clock take uses its own cumulative PostSimulation time. Position and velocity use linear interpolation and rotations use the shortest quaternion arc on ree’s 60 Hz grid. Final error and spread stop at the last shared sample. Verified frame clocks use their recorded samples directly. Notes compare at their authored PH checkpoints. Event offsets include the possible firing interval in seconds. JSON gives native durations, interpolation brackets and coverage.", "",
		`Errors are relative to Roblox take 1. Spread is the largest distance between Roblox takes. The Takes column marks recordings read from the local archive. A dash means no measurement. The time ratio divides single-worker ree milliseconds per simulated second by Roblox’s. At ${heavyCpuPercent}% host CPU use or above in any measured run, the time column flags the load. A diverged scene can do different work on the two engines.`, "",
		"| Scenario | Status | Takes | Time alignment | First divergent frame | Max / final position error (studs) | Max rotation error (°) | Max velocity error (studs/s / rad/s) | Roblox position spread (studs) | Events matched / missing / extra | ree / Roblox time | Observed Roblox outcomes and recapture |",
		"| --- | --- | ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |"];
	for (const r of report.rows) {
		const detail = r.error ? ` (${r.error.replace(/[\r\n|]/g, " ").slice(0, 120)})` : "";
		const events = r.events;
		const takes = r.takes == null ? "—" : String(r.takes) + (r.reference?.storage === "local archive" ? " (archive)" : "");
		const sampling = r.sampling ? outcomeCounts(r) + (r.sampling.needsMoreTakes ? ". Needs more takes. `" + r.sampling.command + "`" : "") : "—";
		out.push(`| ${r.name} | ${r.status}${detail} | ${takes} | ${timeLabel(r) || "—"} | ${r.first?.frame ?? "—"} | ${fmt(r.max?.position)} / ${fmt(r.final?.position)} | ${fmt(r.max?.rotation)} | ${fmt(r.max?.linear)} / ${fmt(r.max?.angular)} | ${fmt(r.spread?.position)} | ${events ? [events.matched, events.missing, events.extra].join(" / ") : "—"} | ${timingFlag(r.perf) ?? fmt(r.perf?.ratio)} | ${sampling} |`);
	}
	return out.join("\n") + "\n";
}

function explain(r) {
	if (r.sides) console.log("Alignment: " + timeLabel(r));
	if (r.sampling) console.log("Roblox outcomes: " + outcomeCounts(r));
	if (!r.first) {
		console.log(r.name, r.status, r.error ?? "");
		if (r.error === "incomplete simulated-time coverage") console.log("The shared observations fit. A full motion comparison needs a capture that covers the complete interval.");
		return;
	}
	const d = r.first;
	console.log(`\n${r.name}, frame ${d.frame} (${d.side}), ${d.label}, ${d.field}`);
	if (d.time) {
		console.log(`${d.time.basis}, ${fmt(d.time.seconds)} s on ree`);
		for (const [i, source] of (d.time.robloxSources ?? []).entries()) {
			if (source?.sourceFrames) console.log(`  Roblox ${i+1}: PH ${source.sourceFrames.join("–")}, ${source.seconds.map(fmt).join("–")} s, weight ${fmt(source.weight)}`);
			else if (source) console.log(`  Roblox ${i+1}: authored PH ${source.ph}, ${source.intervalSeconds?.map(fmt).join("–") ?? "unknown"} s`);
		}
	}
	if (d.outside?.length) console.log("Outside tolerance: " + d.outside.join(", "));
	const headers = ["quantity", "ree", ...d.roblox.map((_, i) => "Roblox " + (i + 1))];
	console.log(headers.join("\t"));
	if (d.field === "pose and velocities" || d.field === "humanoid") {
		const fields = quantities[d.field === "humanoid" ? "h" : "f"];
		fields.forEach((f,i) => console.log([f, ...[d.ree, ...d.roblox].map(v => v?.[i] ?? "absent")].join("\t")));
	} else console.log([d.field, d.ree, ...d.roblox].map(v => JSON.stringify(v)).join("\t"));
}

export async function main(argv) {
	const opts = options(argv);
	if (opts.help) {
		console.log(guide + "\n\nOptions: --takes N, --workers 1..4, --ree executable, --out directory, --json file, --ci. Use perf --ree-only for local timing, or --capture to retake the full selection.");
		return;
	}
	const requested = opts.explain ? [opts.explain] : opts.names;
	let all = null, items;
	if (requested.length && !opts.ci && !(opts.compact && opts.decimal)) {
		items = scenariosDirect(requested);
	}
	if (!items) {
		all = await scenariosAsync();
		items = selected(all, requested);
	}
	const scratch = fs.mkdtempSync(path.join(os.tmpdir(), "ree-physics-"));
	let keep = false;
	try {
		if (opts.restore) {
			let changed = 0;
			for (const s of items) if (restoreStoredCapture(s, cacheDirectory(), opts.takes)) changed++;
			console.log(`Restored ${changed} of ${items.length} recordings from the raw cache. ${items.length - changed} already retained every measured value.`);
			console.log("Next: " + command + " run"); return;
		}
		if (opts.clock) {
			const manifest = path.join(scratch, "capture.json");
			atomic(manifest, JSON.stringify({ names: [], takes: 0, workers: 1, scratch, timing: false, calibration: true, ree: opts.ree && path.resolve(opts.ree) }));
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
		if (opts.capture) { capture(items, opts, scratch); console.log("Next: " + command); return; }
		const timed = new Set(opts.perf ? timingSelection(items, opts.names.length > 0) : []);
		const ree = path.resolve(opts.ree || process.env.REE_BIN || path.join(here, "../../target/release", process.platform === "win32" ? "ree.exe" : "ree"));
		if (opts["ree-only"]) {
			const { active, build } = inspectReeBinary(ree, true);
			if (!active) throw new Error("Use --ree with a release that supports --physics on and per-frame timing.");
			fs.mkdirSync(path.join(scratch, "empty"));
			const rows = [];
			for (const s of timed) {
				try { rows.push(localPerformance(s, ree, scratch, ["--physics", "on"])); }
				catch (error) { rows.push({ name: s.name, sourceHash: s.hash, error: error.message }); }
			}
			const errors = rows.filter(r => r.error);
			console.log(`${rows.length - errors.length} timed locally with one ree worker, ${errors.length} timing errors.`);
			for (const row of rows) {
				if (row.error) { console.error(row.name + ": " + row.error); continue; }
				for (const [side, data] of Object.entries(row.bySide))
					console.log(`${row.name} ${side}: ${fmt(data.reeMs)} ms per simulated second (PH ${row.firstPH}–${row.lastPH}, ${timingFlag(data) ?? "comparable"}).`);
			}
			if (opts.json) atomic(path.resolve(opts.json), JSON.stringify({ engine: "physics on", build, rows }) + "\n");
			if (errors.length) process.exitCode = 1;
			return;
		}
		const supplemental = new Map([...timed].map(s => [s, cohortEvidence(s)]));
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
			if (needsTiming.length) capture(needsTiming, { ...opts, pending: true }, scratch);
		}
		const writeScoreboard = Boolean(opts.out || (!opts.ci && !opts.explain && !opts.names.length && !opts.json));
		const needPrevious = Boolean(opts.ci || writeScoreboard || opts.json);
		const { active, build } = inspectReeBinary(ree, !opts.ci && (needPrevious || Boolean(opts.json)));
		process.env.REE_PHYSICS = "1";
		const extra = active ? ["--physics", "on"] : [];
		fs.mkdirSync(path.join(scratch, "empty"));
		const previousFile = path.join(here, "scoreboard.json");
		const [runs, previous, truthPrep, expectedBytes] = await Promise.all([
			runPhysicsBatchAsync(ree, items, scratch, extra),
			needPrevious
				? fsp.readFile(previousFile, "utf8").then(JSON.parse).catch(err => (err.code === "ENOENT" ? null : Promise.reject(err)))
				: Promise.resolve(null),
			prepareTruthsAsync(items, timed),
			opts.ci ? bytesAsync() : Promise.resolve(null),
		]);
		const { prefetched, prepared } = truthPrep;
		const saved = new Map((previous?.build === build ? previous?.rows ?? [] : []).map(r => [r.name, storedTiming(r.perf)]));
		const rows = [];
		for (let j = 0; j < items.length; j++) {
			const s = items[j];
			const missing = [...new Set(runs[j].messages.filter(message => /\bmissing:|is not a valid member of/.test(message)))];
			const prepEntry = prepared.get(s.name);
			let row, truth = null;
			try { ({ row, truth } = score(s, runs[j], prepEntry, prefetched)); }
			catch (err) { row = { name: s.name, context: s.context, tags: [...s.tags], status: "error", error: err.message,
				...(err instanceof ArchiveUnavailable ? { reference: err.reference } : {}) }; }
			try {
				const previousTiming = saved.get(s.name);
				const evidence = supplemental.get(s) ?? (previousTiming?.coverage === "declared PH windows" ? cohortEvidence(s) : null);
				if (evidence && evidence.roles[s.context].length >= opts.takes) {
					const key = digest(JSON.stringify(evidence));
					if (timed.has(s)) row.perf = { ...performanceFromCohorts(s, evidence, ree, scratch, extra), key };
					else if (previousTiming?.key === key) row.perf = previousTiming;
				} else if (timed.has(s) || previousTiming) {
					let key = !timed.has(s) && prepEntry?.ok ? prepEntry.timingKey : null;
					if (key === null) {
						truth ??= readPrefetchedTimingTruth(s, prefetched);
						key = timingSamplesKey(s, truth);
					}
					if (timed.has(s)) {
						try { row.perf = { ...timePhysics(s, truth, ree, scratch, extra), key }; }
						catch (error) { row.perf = { error: error.message, key }; }
					}
					else if (previousTiming?.key === key) row.perf = previousTiming;
				}
			} catch (err) { row.perf = { error: err.message }; }
			rows.push({ ...row, missing });
		}
		rows.sort(order);
		const totals = Object.fromEntries(statuses.map(st => [st, rows.filter(r => r.status === st).length]));
		const report = { studio, engine: active ? "physics on" : "legacy free flight", build, totals, rows };
		const worst = rows.find(r => r.status === "diverged") ?? rows[0];
		const timedRows = rows.filter(r => r.perf && !r.perf.error);
		if (opts.perf && opts.names.length && timedRows.length) {
			const slowest = timedRows.filter(r => Number.isFinite(r.perf.ratio)).sort((a,b) => b.perf.ratio - a.perf.ratio)[0];
			const flagged = timedRows.filter(r => timingFlag(r.perf)).length;
			console.log(`${timedRows.length} timed with one ree worker, ${flagged} flagged, ${rows.length - timedRows.length} timing errors.${slowest ? " Highest comparable ree/Roblox ratio " + fmt(slowest.perf.ratio) + "× in " + slowest.name + "." : ""}`);
		} else console.log(`${rows.length} scenarios: ${scoreSummary(totals, rows)}. Worst: ${worst?.name ?? "none"}${worst?.error ? " — " + worst.error : worst?.first ? " at frame " + worst.first.frame + ", max " + fmt(worst.max.position) + " studs" : ""}.`);
		console.log(referenceSummary(rows));
		if (opts.explain) explain(rows[0]);
		if (opts.json) atomic(path.resolve(opts.json), JSON.stringify(report) + "\n");
		const incompleteProject = writeScoreboard && path.resolve(opts.out || here) === here && rows.some(r => r.reference?.coverage === "unavailable");
		if (incompleteProject) console.error("The project scoreboard requires every archived reference. Use --out <directory> to save this checkout’s coverage.");
		if (!incompleteProject && (opts.out || (!opts.ci && !opts.explain && !opts.names.length && !opts.json))) {
			const out = path.resolve(opts.out || here);
			if (out === here && !opts.names.length && !opts.explain && !opts.ci) {
				const file = path.join(here, "known.json"), existing = read(file);
				const next = updateKnown(existing, previous, rows);
				const protectedSet = new Set(next.matched);
				for (const s of items) if (protectedSet.has(s.name)) protectFixture(s);
				if (JSON.stringify(next) !== JSON.stringify(existing)) atomic(file, JSON.stringify(next, null, 2) + "\n");
			}
			atomic(path.join(out, "scoreboard.md"), markdown(report));
			atomic(path.join(out, "scoreboard.json"), JSON.stringify(report) + "\n");
		}
		const timingErrors = rows.filter(r => r.perf?.error);
		if (opts.perf) for (const r of rows.filter(r => r.perf)) {
			if (r.perf.error) console.error(`${r.name} timing failed: ${r.perf.error}`);
			else {
				console.log(`${r.name}: ${timingFlag(r.perf) ?? fmt(r.perf.ratio) + "× Roblox"} (${fmt(r.perf.reeMs)} / ${fmt(r.perf.robloxMs)} ms per simulated second)${r.perf.coverage ? " across " + r.perf.coverage : ""}${r.perf.reason ? " — " + r.perf.reason : ""}`);
				for (const [side, data] of Object.entries(r.perf.bySide)) for (const c of data.cohorts ?? [])
					console.log(`  ${side} ${r.perf.unit ? r.perf.unit + "=" : ""}${c.label}, PH ${c.first}–${c.last}: ${timingFlag(c) ?? fmt(c.ratio) + "×"} (${fmt(c.reeMs)} / ${fmt(c.robloxMs)} ms/s)`);
			}
		}
		if (!argv.length) console.log("\n" + guide);
		if (opts.ci) {
			const known = read(path.join(here, "known.json"));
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
	} catch (error) {
		if (opts.capture || opts.clock || (opts.perf && fs.existsSync(path.join(scratch, "capture.json")))) {
			keep = true;
			throw new Error(`${error.message}\nCapture diagnostics: ${scratch}`);
		}
		throw error;
	} finally {
		// mkdtemp above created this folder solely for this invocation.
		if (!keep && path.dirname(fs.realpathSync(scratch)) === fs.realpathSync(os.tmpdir())) fs.rmSync(scratch, { recursive: true, force: true, maxRetries: 5, retryDelay: 100 });
	}
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
	const args = process.argv.slice(2);
	try { await main(args); } catch (error) {
		console.error(error.message);
		if (!args.length) console.error("\n" + guide);
		process.exitCode = 1;
	}
}
