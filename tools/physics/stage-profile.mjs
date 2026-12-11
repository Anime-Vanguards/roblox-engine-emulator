// Where a board's time goes (run.mjs --profile-stages): busy milliseconds per stage, the board's wall time and the
// process's peak memory. Stages overlap (r-engine runs the next scenes while this process scores the last ones), so the
// stage times can add up to more than the wall time; each is the sum of that stage's own spans.
// Off unless asked for: every call is a plain pass-through then.
const totals = new Map();
let enabled = false, started = 0;

export function profileStages(on) {
	enabled = Boolean(on);
	totals.clear();
	started = performance.now();
}

export const profiling = () => enabled;

// Adds a span of `ms` to a stage, with a count.
export function addStage(name, ms, count = 1) {
	if (!enabled) return;
	const entry = totals.get(name) ?? { ms: 0, count: 0 };
	entry.ms += ms;
	entry.count += count;
	totals.set(name, entry);
}

// Times fn (sync or async) under a stage.
export function stage(name, fn) {
	if (!enabled) return fn();
	const t = performance.now();
	let out;
	try { out = fn(); } catch (error) { addStage(name, performance.now() - t); throw error; }
	if (out && typeof out.then === "function") return out.finally(() => addStage(name, performance.now() - t));
	addStage(name, performance.now() - t);
	return out;
}

export function stageReport() {
	const usage = process.resourceUsage();
	return {
		wallMs: Math.round(performance.now() - started),
		peakRssMB: Math.round(usage.maxRSS / 1024),
		cpuUserMs: Math.round(usage.userCPUTime / 1000),
		stages: Object.fromEntries([...totals].map(([name, { ms, count }]) => [name, { ms: Math.round(ms), count }])),
	};
}

export function stageLine() {
	const r = stageReport();
	return `Profile: wall ${r.wallMs} ms, node peak ${r.peakRssMB} MB, node CPU ${r.cpuUserMs} ms; ` +
		Object.entries(r.stages).map(([name, { ms, count }]) => `${name} ${ms} ms (${count})`).join(", ");
}
