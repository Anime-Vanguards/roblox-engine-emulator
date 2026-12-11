import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { spawnSync } from "node:child_process";
import { solver } from "./scenario.mjs";

export const heavyCpuPercent = 75;

// A core's clock falls as the rest of the machine gets busier, and CPU-bound work takes that much longer. A lane reports
// the clock its core held during the run (coreGhz.run). Times stay as measured; beside them goes the time at this one
// clock, which narrows the spread of a CPU-bound scene and does nothing for a memory-bound one.
export const referenceClockGhz = Number(process.env.R_ENGINE_PHYSICS_CLOCK_GHZ) > 0 ? Number(process.env.R_ENGINE_PHYSICS_CLOCK_GHZ) : 5;

// The median of the samples' times as they would read at the reference clock, or null when any sample has no clock
// reading: a time used as measured among restated ones would stand several percent high.
export function atReferenceClock(samples, time) {
	if (!samples.length || !samples.every(t => t.host?.clock?.scale > 0)) return null;
	const times = samples.map(t => time(t) * t.host.clock.scale).sort((a, b) => a - b), mid = times.length >> 1;
	return times.length % 2 ? times[mid] : (times[mid - 1] + times[mid]) / 2;
}

// A timing lane runs one command on a core that no other work is scheduled on and reports how quiet the core was:
// `<launcher> lane --quiet --report <file> -- <command...>`. R_ENGINE_PHYSICS_LANE names the launcher; "off" times without one.
let laneLauncher, laneSequence = 0;
function timingLaneLauncher() {
	if (laneLauncher !== undefined) return laneLauncher;
	let launcher = process.env.R_ENGINE_PHYSICS_LANE;
	laneLauncher = null;
	// A launcher without the lane command exits non-zero here.
	if (launcher && launcher !== "off" && spawnSync(launcher, ["lane"], { windowsHide: true, timeout: 10_000 }).status === 0) laneLauncher = launcher;
	return laneLauncher;
}

export function timingLaneNotice() {
	return timingLaneLauncher()
		? `Timing each r-engine run on the timing lane (one core, kept clear of other work). Times are as measured, with the time at a ${referenceClockGhz} GHz core clock beside them when the lane read the clock. A ratio needs that core reserved and quiet, whatever the host load.`
		: `Timing without a reserved core; a ratio needs host CPU under ${heavyCpuPercent}%.`;
}

function schedulerSnapshot() {
	let statusFile = process.env.R_ENGINE_PHYSICS_HOST_STATUS;
	if (!statusFile) return { mode: process.platform === "win32" ? "unknown" : "not applicable" };
	const file = path.resolve(statusFile);
	try {
		if (Date.now() - fs.statSync(file).mtimeMs > 30_000) return { mode: "unknown" };
		const state = JSON.parse(fs.readFileSync(file, "utf8").replace(/^\uFEFF/, ""));
		return { mode: typeof state.mode === "string" && state.mode ? state.mode : "unknown",
			interacting: typeof state.interacting === "boolean" ? state.interacting : null };
	} catch {
		return { mode: "unknown" };
	}
}

function cpuSnapshot() {
	let idle = 0, total = 0;
	for (const { times } of os.cpus()) {
		idle += times.idle;
		total += times.user + times.nice + times.sys + times.idle + times.irq;
	}
	return { idle, total };
}

// Scope the worker setting to this synchronous timing launch. Parity and Studio inherit their original environment.
// `run` gets a function that puts a command on the timing lane: spawnSync(...lane(r-engine, args), options).
export function measureREngine(run) {
	const previous = process.env.RAYON_NUM_THREADS;
	const launcher = timingLaneLauncher();
	process.env.RAYON_NUM_THREADS = "1";
	try {
		for (let retries = 0; ; retries++) {
			const report = path.join(os.tmpdir(), `r-engine-timing-lane-${process.pid}-${laneSequence++}.json`);
			let onLane = false;
			const lane = (command, args) => {
				if (!launcher) return [command, args];
				onLane = true;
				// R_ENGINE_PHYSICS_LANE_ARGS adds the launcher's own options, such as one that also clears the core's cache neighbours.
				const extra = String(process.env.R_ENGINE_PHYSICS_LANE_ARGS || "").split(/\s+/).filter(Boolean);
				return [launcher, ["lane", "--quiet", "--report", report, ...extra, "--", command, ...args]];
			};
			const schedulerStart = schedulerSnapshot(), start = cpuSnapshot(), startedAt = Date.now();
			const value = run(lane);
			const end = cpuSnapshot(), ticks = end.total - start.total, idle = end.idle - start.idle;
			const cpuBusyPercent = ticks > 0 && idle >= 0 && idle <= ticks ? 100 * (1 - idle / ticks) : null;
			const host = { workers: 1, cpuBusyPercent, schedulerStart, schedulerEnd: schedulerSnapshot(),
				startedAt, durationMs: Date.now() - startedAt };
			if (onLane) {
				try { host.lane = JSON.parse(fs.readFileSync(report, "utf8")); } catch { host.lane = { reserved: false, quiet: false, note: "no lane report" }; }
				fs.rmSync(report, { force: true });
				if (retries) host.lane.retries = retries;
				const ghz = host.lane.coreGhz?.run;
				if (ghz > 0) host.clock = { ghz, referenceGhz: referenceClockGhz, scale: ghz / referenceClockGhz };
				// Interrupts or other work reached the reserved core during this run, or the lane could not read its clock
				// (the time then has no restated one beside it): time it again, twice at most.
				if (host.lane.reserved && (!host.lane.quiet || !host.clock) && retries < 2) continue;
			}
			return { value, host };
		}
	} finally {
		if (previous === undefined) delete process.env.RAYON_NUM_THREADS;
		else process.env.RAYON_NUM_THREADS = previous;
	}
}

export function timingHost(samples, requireLane = solver.name === "nextgen") {
	const runs = samples.map(s => s.host);
	const loads = runs.map(r => r?.cpuBusyPercent).filter(Number.isFinite);
	const schedulerModes = [...new Set(runs.flatMap(r => [r?.schedulerStart?.mode, r?.schedulerEnd?.mode]).filter(Boolean))];
	const schedulerKnown = runs.every(r => r?.schedulerStart?.mode && r?.schedulerEnd?.mode) && !schedulerModes.includes("unknown");
	const workers = runs.length && runs.every(r => r?.workers === 1) ? 1 : null;
	const cpuBusyRange = loads.length ? [Math.min(...loads), Math.max(...loads)] : null;
	// Runs on a reserved core are judged by that core: quiet there is comparable at any host load.
	const lanes = runs.map(r => r?.lane), reserved = runs.length > 0 && lanes.every(l => l?.reserved);
	const clocks = runs.map(r => r?.clock?.ghz).filter(ghz => ghz > 0);
	let status = "comparable";
	if (reserved) status = !workers ? "unrecorded" : lanes.every(l => l.quiet) ? "comparable" : "lane-busy";
	else if (requireLane) status = "lane-unreserved";
	else if (cpuBusyRange && cpuBusyRange[1] >= heavyCpuPercent) status = "heavy-load";
	else if (!workers || loads.length !== runs.length || !schedulerKnown) status = "unrecorded";
	const lane = reserved ? { cpus: lanes[0].run ?? lanes[0].cpus, interruptPercent: Math.max(...lanes.map(l => l.runInterruptPct ?? 0)), siblingPercent: Math.max(...lanes.map(l => l.siblingBusyPct ?? 0)),
		clockGhz: clocks.length === runs.length ? [Math.min(...clocks), Math.max(...clocks)] : null, referenceClockGhz } : undefined;
	// A run that got no reserved core, or lost it before it ended, falls back to the host-load rule.
	const unreserved = !reserved && lanes.some(l => l);
	return { status, workers, cpuBusyRange, schedulerModes, heavyCpuPercent, ...(lane ? { lane } : {}), ...(unreserved ? { laneUnreserved: true } : {}) };
}

export function qualifyTiming(metric, host) {
	const observedRatio = metric.observedRatio ?? metric.ratio ?? null;
	return { ...metric, host, observedRatio, ratio: host.status === "comparable" ? observedRatio : null };
}

// Older scoreboards have the original samples but no observed host conditions.
export function storedTiming(perf) {
	if (!perf || perf.error || perf.host) return perf;
	const host = timingHost([]);
	const side = metric => qualifyTiming({ ...metric,
		...(metric.cohorts ? { cohorts: metric.cohorts.map(c => qualifyTiming(c, host)) } : {}) }, host);
	return { ...side(perf), ...(perf.bySide ? {
		bySide: Object.fromEntries(Object.entries(perf.bySide).map(([name, value]) => [name, side(value)])),
	} : {}) };
}

export function timingFlag(perf) {
	if (!perf || perf.error) return null;
	if (perf.host?.status === "lane-unreserved") return "Timing lane not reserved";
	if (perf.host?.status === "lane-busy") return `Reserved core not quiet (${perf.host.lane.interruptPercent.toFixed(1)}% interrupts, ${perf.host.lane.siblingPercent.toFixed(1)}% other work on its sibling)`;
	if (perf.host?.status === "heavy-load") return `High host load (${Math.round(perf.host.cpuBusyRange[1])}% CPU${perf.host.laneUnreserved ? ", timing lane not reserved" : ""})`;
	if (perf.host?.status !== "comparable") return "Host conditions unavailable";
	return null;
}
