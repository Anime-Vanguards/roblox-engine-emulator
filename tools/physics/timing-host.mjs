import fs from "node:fs";
import os from "node:os";
import path from "node:path";

export const heavyCpuPercent = 75;

function schedulerSnapshot() {
	let statusFile = process.env.REE_PHYSICS_HOST_STATUS;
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
export function measureRee(run) {
	const previous = process.env.RAYON_NUM_THREADS;
	const schedulerStart = schedulerSnapshot(), start = cpuSnapshot(), startedAt = Date.now();
	process.env.RAYON_NUM_THREADS = "1";
	try {
		const value = run();
		const end = cpuSnapshot(), ticks = end.total - start.total, idle = end.idle - start.idle;
		const cpuBusyPercent = ticks > 0 && idle >= 0 && idle <= ticks ? 100 * (1 - idle / ticks) : null;
		const host = { workers: 1, cpuBusyPercent, schedulerStart, schedulerEnd: schedulerSnapshot(),
			startedAt, durationMs: Date.now() - startedAt };
		return { value, host };
	} finally {
		if (previous === undefined) delete process.env.RAYON_NUM_THREADS;
		else process.env.RAYON_NUM_THREADS = previous;
	}
}

export function timingHost(samples) {
	const runs = samples.map(s => s.host);
	const loads = runs.map(r => r?.cpuBusyPercent).filter(Number.isFinite);
	const schedulerModes = [...new Set(runs.flatMap(r => [r?.schedulerStart?.mode, r?.schedulerEnd?.mode]).filter(Boolean))];
	const schedulerKnown = runs.every(r => r?.schedulerStart?.mode && r?.schedulerEnd?.mode) && !schedulerModes.includes("unknown");
	const workers = runs.length && runs.every(r => r?.workers === 1) ? 1 : null;
	const cpuBusyRange = loads.length ? [Math.min(...loads), Math.max(...loads)] : null;
	let status = "comparable";
	if (cpuBusyRange && cpuBusyRange[1] >= heavyCpuPercent) status = "heavy-load";
	else if (!workers || loads.length !== runs.length || !schedulerKnown) status = "unrecorded";
	return { status, workers, cpuBusyRange, schedulerModes, heavyCpuPercent };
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
	if (perf.host?.status === "heavy-load") return `High host load (${Math.round(perf.host.cpuBusyRange[1])}% CPU)`;
	if (perf.host?.status !== "comparable") return "Host conditions unavailable";
	return null;
}
