import fs from "node:fs";
import path from "node:path";
import { spawnSync } from "node:child_process";
import { runBatch } from "../parity/run.mjs";
import { rEngineRun } from "./scenario.mjs";
import { timingTakes } from "./truth.mjs";
import { parseTrace } from "./trace.mjs";
import { windowRate } from "./cohorts.mjs";
import { atReferenceClock, measureREngine, qualifyTiming, timingHost } from "./timing-host.mjs";

export function median(values) {
	const sorted = [...values].sort((a, b) => a - b);
	const middle = Math.floor(sorted.length / 2);
	return sorted.length % 2 ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) / 2;
}

function withWallProfile(file, run) {
	const options = { R_INTERFACE_LUAU_PROFILE: file, R_INTERFACE_LUAU_PROFILE_CLOCK: "host", R_INTERFACE_LUAU_PROFILE_UNIT: "ms" };
	const saved = new Map(Object.keys(options).map(key => [key, process.env[key]]));
	Object.assign(process.env, options);
	try { return run(); }
	finally {
		for (const [key, value] of saved) {
			if (value === undefined) delete process.env[key];
			else process.env[key] = value;
		}
	}
}

export function timingWindow(s, summary, side = s.context, clock = summary.physicsTiming) {
	const output = summary.output.filter(e => e.kind === "print" && (s.context !== "loopback" || e.side === side));
	const marks = output.filter(e => /^PH-FRAME \d+$/.test(e.message));
	const at = n => marks.find(e => e.message === "PH-FRAME " + n);
	if (!at(s.perfFrom) || !at(s.frames)) throw new Error("r-engine omitted a physics timing window boundary");
	// A PostSimulation print timestamps the end of the zero-based scheduler step.
	const first = Math.round(at(s.perfFrom).time * summary.fps) - 1;
	const last = Math.round(at(s.frames).time * summary.fps) - 1;
	const frames = clock.frames.filter(f => f.frame >= first && f.frame <= last);
	if (frames.length !== s.frames - s.perfFrom + 1 || last - first + 1 !== frames.length) throw new Error("r-engine physics timing window is incomplete");
	let ns = 0, simulated = 0, skipped = 0;
	for (const [i, f] of frames.entries()) {
		if (f.frame !== first + i || !(f.dt > 0) || !Number.isSafeInteger(f.wallNs) || f.wallNs < 0 || typeof f.skipped !== "boolean") throw new Error("invalid r-engine physics timing sample");
		ns += f.wallNs; simulated += f.dt;
		if (f.skipped) skipped++;
	}
	const series = frames.map((f, i) => [s.perfFrom + i, f.wallNs, f.dt]);
	const notes = output.filter(e => e.message.startsWith("PH-NOTE ")).map(e => e.message.slice(8));
	const observations = notes.length ? Object.fromEntries(parseTrace([...notes, "PH-END " + notes.length].join("\n"), s.frames).notes) : {};
	return { wall: { [side]: ns / 1e6 }, simulated, frames: frames.length, skipped, first, last, repeats: 1, series, observations };
}

function nativeSample(s, rEngine, scratch, extra) {
	const run = rEngineRun(s, scratch, extra, 1, "timing");
	fs.writeFileSync(run.harness, run.text);
	const { value: result, host } = measureREngine(lane => spawnSync(...lane(rEngine, ["run", "--harness", run.harness, ...run.args]), {
		env: { ...process.env, R_ENGINE_PHYSICS_TIMING: "1" }, encoding: "utf8", windowsHide: true,
		timeout: 300_000, maxBuffer: 128 * 1024 * 1024,
	}));
	if (result.error || result.status !== 0) throw result.error || new Error("r-engine timing failed: " + result.stderr.slice(-500));
	const summary = JSON.parse(result.stdout.trim().split("\n").at(-1));
	if (!summary.done) throw new Error("r-engine timing run did not finish");
	if (s.context !== "loopback") return summary.physicsTiming ? { ...timingWindow(s, summary), host } : null;
	// start_loopback returns the client's emulator. Older CORE summaries expose only its clock.
	const clocks = summary.physicsTimingBySide ?? (summary.physicsTiming ? { client: summary.physicsTiming } : {});
	return Object.fromEntries(Object.entries(clocks).map(([side, clock]) => [side, { ...timingWindow(s, summary, side, clock), host }]));
}

function nativeSamplesBySide(s, rEngine, scratch, extra) {
	const first = extra.includes("--physics") ? nativeSample(s, rEngine, scratch, extra) : null;
	if (!first || (s.context === "loopback" && !Object.keys(first).length)) return {};
	const runs = [first, nativeSample(s, rEngine, scratch, extra), nativeSample(s, rEngine, scratch, extra)];
	if (s.context !== "loopback") return { [s.context]: runs };
	return Object.fromEntries(Object.keys(first).map(side => [side, runs.map(run => run[side])]));
}

export function localPerformance(s, rEngine, scratch, extra) {
	const samples = nativeSamplesBySide(s, rEngine, scratch, extra);
	const roles = s.context === "loopback" ? ["server", "client"] : [s.context];
	const bySide = {};
	for (const side of roles) {
		if (!samples[side]) throw new Error(`Use an r-engine release with per-frame ${side} physics timing.`);
		const runs = samples[side];
		const rates = runs.map(t => t.wall[side] / t.simulated);
		bySide[side] = { rEngineMs: median(rates), rEngineAtClockMs: atReferenceClock(runs, t => t.wall[side] / t.simulated), rEngineRange: [Math.min(...rates), Math.max(...rates)],
			host: timingHost(runs), samples: runs };
	}
	return { name: s.name, sourceHash: s.hash, context: s.context, firstPH: s.perfFrom, lastPH: s.frames, bySide };
}

function rates(rEngine, roblox) {
	const rEngineMs = rEngine.length ? median(rEngine) : null, robloxMs = median(roblox);
	return { rEngineMs, robloxMs, ratio: rEngineMs !== null && robloxMs > 0 ? rEngineMs / robloxMs : null,
		rEngineRange: rEngine.length ? [Math.min(...rEngine), Math.max(...rEngine)] : null, robloxRange: [Math.min(...roblox), Math.max(...roblox)] };
}

function cohortReport(cohorts, rEngine, roblox) {
	const host = timingHost(rEngine);
	return cohorts.map(c => {
		const window = t => windowRate(t.series, c.first, c.last);
		const measured = roblox.map(window), emulated = rEngine.map(t => ({ ...window(t), host: t.host }));
		const lastNote = t => t.observations?.[c.witness]?.find(note => note.frame >= c.first && note.frame <= c.last)?.value ?? null;
		return qualifyTiming({ ...c, ...rates(emulated.map(x => x.msPerSecond), measured.map(x => x.msPerSecond)), rEngine: emulated, roblox: measured,
			...(c.witness ? { witnessValues: { rEngine: rEngine.map(lastNote), roblox: roblox.map(lastNote) } } : {}) }, host);
	});
}

// Older instruments measured only the declared windows. Sum those same PH frames on r-engine.
// Opposite-role recordings are independent executions, each with its own native session.
export function performanceFromCohorts(s, evidence, rEngine, scratch, extra) {
	const sides = {}, samples = {}, byTake = {};
	for (const [side, recorded] of Object.entries(evidence.roles)) {
		const run = { ...s, context: side, cohorts: evidence.cohorts };
		const emulated = nativeSamplesBySide(run, rEngine, scratch, extra)[side] ?? [];
		const cohorts = cohortReport(evidence.cohorts, emulated, recorded);
		function across(key, count) {
			return Array.from({ length: count }, (_, i) => {
				const windows = cohorts.map(c => c[key][i]);
				return windows.reduce((n, w) => n + w.wallNs, 0) / 1e6 / windows.reduce((n, w) => n + w.dt, 0);
			});
		}
		sides[side] = { ...qualifyTiming(rates(across("rEngine", emulated.length), across("roblox", recorded.length)), timingHost(emulated)), cohorts };
		samples[side] = emulated;
		byTake[side] = recorded;
	}
	const primary = sides[s.context];
	return { ...qualifyTiming(primary, timingHost(Object.values(samples).flat())), bySide: sides, samples, byTake, unit: evidence.unit, coverage: "declared PH windows",
		method: "host physics step / recorded PreSimulation–PostSimulation", referenceSource: evidence.sourceHash,
		...(primary.rEngineMs === null ? { reason: "Use an r-engine release with per-frame physicsTiming.wallNs for cohort ratios." } : {}) };
}

export function performance(s, truth, rEngine, scratch, extra) {
	const byTake = timingTakes(truth).map(take => {
		const times = Object.values(take).map(v => v.timing);
		if (times.some(t => !t || !(t.simulated > 0) || !(t.wall > 0))) throw new Error("capture has no complete physics timing");
		// In paired play the two real processes overlap. Their per-role times are retained separately.
		return Object.fromEntries(Object.entries(take).map(([side, { timing: t }]) => [side, { ...t, msPerSecond: 1000 * t.wall / t.simulated }]));
	});
	if (byTake.length < 2) throw new Error("Capture two exclusive timing takes with capture --perf");
	const sides = Object.keys(byTake[0]);
	const windowFrames = s.frames - s.perfFrom + 1;
	let sequence = 0;
	function profile(repeats) {
		const wall = Object.fromEntries(sides.map(side => [side, 0]));
		// Paired repetitions get fresh connected worlds. Single-role scenarios reset their own
		// scene between repetitions in one process. The counters only run in the declared window.
		const launches = s.context === "loopback" ? repeats : 1;
		for (let i = 0; i < launches; i++) {
			const file = path.join(scratch, `perf-${sequence++}.folded`);
			const [ran] = withWallProfile(file, () => runBatch(rEngine, [rEngineRun(s, scratch, extra, repeats / launches, true)]));
			if (ran.errors.length) throw new Error([...ran.errors, ...ran.messages].join(", "));
			for (const line of fs.readFileSync(file, "utf8").split(/\r?\n/)) {
				const match = /^physics-(server|client);\(r-engine engine step: physics\) (\d+)$/.exec(line);
				if (match && Object.hasOwn(wall, match[1])) wall[match[1]] += Number(match[2]);
			}
		}
		return { wall, simulated: windowFrames * repeats / 60, repeats };
	}
	function sample(repeats) {
		const { value, host } = measureREngine(() => profile(repeats));
		return { ...value, host };
	}
	const host = nativeSamplesBySide(s, rEngine, scratch, extra);
	const sampledSides = sides.filter(side => !host[side]);
	let sampled = [];
	if (sampledSides.length) {
		const limit = s.context === "loopback" ? 64 : Math.max(2, Math.min(512, Math.floor(65000 / s.frames)));
		let repeats = 2;
		let first = sample(repeats);
		while (Math.min(...sampledSides.map(side => first.wall[side])) < 5 && repeats < limit) {
			repeats = Math.min(limit, repeats * 2);
			first = sample(repeats);
		}
		sampled = [first, sample(repeats), sample(repeats)];
	}
	const bySide = {};
	for (const side of sides) {
		const samples = host[side] ?? sampled;
		const rEngineTimes = samples.map(t => t.wall[side] / t.simulated);
		const robloxTimes = byTake.map(t => t[side].msPerSecond);
		const rEngineMs = median(rEngineTimes), robloxMs = median(robloxTimes);
		const method = (host[side] ? "host physics step" : "sampled physics zone") + " / PreSimulation–PostSimulation";
		bySide[side] = qualifyTiming({ method, rEngineMs, rEngineAtClockMs: atReferenceClock(samples, t => t.wall[side] / t.simulated), robloxMs, ratio: rEngineMs > 0 ? rEngineMs / robloxMs : null,
			rEngineRange: [Math.min(...rEngineTimes), Math.max(...rEngineTimes)], robloxRange: [Math.min(...robloxTimes), Math.max(...robloxTimes)] }, timingHost(samples));
		if (s.cohorts?.length) bySide[side].cohorts = cohortReport(s.cohorts, samples.filter(t => t.series), byTake.map(t => t[side]));
	}
	const primary = bySide[s.context === "loopback" ? "server" : s.context];
	const samples = s.context === "loopback" ? (host.server ?? sampled) : (host[s.context] ?? sampled);
	const allSamples = s.context === "loopback" ? sides.flatMap(side => host[side] ?? sampled) : samples;
	return { ...qualifyTiming(primary, timingHost(allSamples)), byTake, bySide, samples, ...(s.context === "loopback" ? { hostSamplesBySide: host } : {}),
		...(primary.observedRatio == null ? { reason: "below profiler resolution" } : {}) };
}
