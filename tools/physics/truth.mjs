import fs from "node:fs";
import path from "node:path";
import { randomUUID } from "node:crypto";
import { brotliCompressSync, brotliDecompressSync, constants, gunzipSync } from "node:zlib";
import { packColumns, unpackColumns } from "./columns.mjs";
import { here, studio, preludeHash, digest } from "./scenario.mjs";
import { checkCadence, parseTrace } from "./trace.mjs";

export const expected = path.join(here, "expected");
export const budget = 20_000_000;
const format = 1;
const compressionThreshold = 2048;
export const truthPath = s => path.join(expected, s.name + ".json");
const read = file => JSON.parse(fs.readFileSync(file, "utf8"));

export function cacheDirectory() {
	if (process.env.REE_PHYSICS_TRUTH_CACHE) return process.env.REE_PHYSICS_TRUTH_CACHE;
	return null;
}

export function atomic(file, data) {
	fs.mkdirSync(path.dirname(file), { recursive: true });
	const temp = file + "." + randomUUID() + ".tmp";
	fs.writeFileSync(temp, data, { flag: "wx" });
	fs.renameSync(temp, file);
}

export function bytes(dir = expected) {
	if (!fs.existsSync(dir)) return 0;
	return fs.readdirSync(dir, { withFileTypes: true }).reduce((sum, e) => {
		const file = path.join(dir, e.name);
		return sum + (e.isDirectory() ? bytes(file) : fs.statSync(file).size);
	}, 0);
}

// Numeric columns stay readable in the fixture. A scalar repeats for the whole span;
// [value, count] within a column repeats one value. Columns shared by two takes are kept once.
function pack(values) {
	if (values.every(v => v === values[0])) return values[0];
	const packed = [];
	for (let i = 0; i < values.length;) {
		let end = i + 1;
		while (end < values.length && values[end] === values[i]) end++;
		if (end - i >= 3) packed.push([values[i], end - i]);
		else for (let j = i; j < end; j++) packed.push(values[i]);
		i = end;
	}
	return packed;
}
function unpack(column, n) {
	if (!Array.isArray(column)) return Array(n).fill(column);
	const result = [];
	for (const item of column) {
		if (Array.isArray(item)) {
			if (!Number.isSafeInteger(item[1]) || item[1] < 1 || item[1] > n - result.length) throw new Error("invalid repeated truth column");
			for (let i = 0; i < item[1]; i++) result.push(item[0]);
		} else result.push(item);
	}
	if (result.length !== n) throw new Error("truth column length differs from its span");
	return result;
}

function checkedSides(s, raw) {
	if (raw.studio !== studio || raw.hash !== s.hash || raw.preludeHash !== preludeHash) throw new Error("capture and checkout keys differ");
	if ((raw.clock && !["frame", "normal", "normal-fallback"].includes(raw.clock)) ||
		(raw.mode && !["trace", "timing"].includes(raw.mode)) || (raw.mode === "timing" && raw.clock && raw.clock !== "normal"))
		throw new Error("invalid capture clock or timing mode");
	const sides = s.context === "loopback" ? ["server", "client"] : [s.context];
	return sides.map(side => {
		const trace = parseTrace(raw.sides[side], s.frames, s.perfFrom);
		if ((raw.mode === "timing" || (!raw.mode && s.tags.has("perf"))) && !trace.timing) throw new Error("missing exclusive performance sample");
		const samples = raw.cadence?.[side];
		const clock = raw.mode || samples ? checkCadence(samples?.dt, samples?.wall, s.frames) : null;
		if (raw.mode === "trace" && (raw.clock === "frame" ? clock.dt.some(dt => Math.abs(dt - 1 / 60) > 1e-6) : clock.slow))
			throw new Error("incomplete or slow shared PostSimulation cadence");
		return [side, trace, clock];
	});
}

export function fixture(s, captures) {
	if (captures.length < 2) throw new Error("at least two takes are required");
	if (new Set(captures.map(raw => raw.clock === "frame")).size > 1) throw new Error("a truth pair must use the same Studio clock");
	const columns = [], byColumn = new Map(), traces = [], byTrace = new Map();
	function column(values) {
		const c = pack(values);
		const key = JSON.stringify(c);
		if (!byColumn.has(key)) { byColumn.set(key, columns.length); columns.push(c); }
		return byColumn.get(key);
	}
	function encode(t) {
		const items = [...t.items].map(([label, { kind, rows }]) => {
			const values = [...rows.values()], spans = [];
			for (let i = 0; i < values.length;) {
				let end = i + 1;
				while (end < values.length && Boolean(values[i]) === Boolean(values[end])) end++;
				const rows = values.slice(i, end);
				spans.push(values[i] ? [end - i, ...values[i].map((_, j) => column(rows.map(r => r[j])))] : [end - i]);
				i = end;
			}
			return [label, kind, rows.keys().next().value, spans];
		});
		const trace = { items, events: [...t.events], notes: [...t.notes] };
		const key = digest(JSON.stringify(trace));
		if (!byTrace.has(key)) { byTrace.set(key, traces.length); traces.push(trace); }
		return byTrace.get(key);
	}
	const takes = captures.map(raw => {
		return Object.fromEntries(checkedSides(s, raw).map(([side, t, clock]) => {
			const timing = t.timing && { ...t.timing };
			if (timing) timing.series = t.samples.map(([frame, seconds, dt]) => [frame, Math.round(seconds * 1e9), dt]);
			if (timing && s.cohorts?.length) timing.observations = Object.fromEntries(t.notes);
			if (timing && t.samples.every(row => row.length === 7)) {
				const avg = i => t.samples.reduce((sum, row) => sum + row[i], 0) / t.samples.length;
				const moving = t.samples.map(row => row[5]);
				Object.assign(timing, { statsStep: avg(3), contacts: avg(4), moving: avg(5), minMoving: Math.min(...moving), maxMoving: Math.max(...moving), fps: avg(6) });
			}
			return [side, { trace: encode(t), ...(timing ? { timing } : {}),
				clock: raw.clock ?? "normal", role: raw.roles?.[side] ?? side,
				...(raw.clockReason ? { clockReason: raw.clockReason } : {}),
				...(clock ? { cadence: { dtColumn: column(clock.dt), maxDt: Math.max(...clock.dt),
					[raw.clock === "frame" ? "maxGameInterval" : "maxWall"]: Math.max(...clock.wall) } } : {}) }];
		}));
	});
	return { format, studio, scenarioHash: s.hash, preludeHash, ...(captures[0].mode ? { captureMode: captures[0].mode } : {}), columns, traces, takes };
}

export function timingTakes(truth) {
	if (truth.timingTakes) return truth.timingTakes;
	if (truth.captureMode === "trace" || !truth.takes.every(t => Object.values(t).every(v => v.timing))) return [];
	return truth.takes.map(take => Object.fromEntries(Object.entries(take).map(([side, v]) => [side, {
		timing: v.timing, clock: v.clock ?? "normal", role: v.role ?? side, ...(v.clockReason ? { clockReason: v.clockReason } : {}),
	}])));
}

const numericColumn = column => Array.isArray(column) && column.every(v =>
	Number.isFinite(v) || (Array.isArray(v) && v.length === 2 && Number.isFinite(v[0]) && Number.isSafeInteger(v[1]) && v[1] > 0));

function mapTimings(truth, transform) {
	const result = { ...truth };
	for (const key of ["takes", "timingTakes"]) {
		if (!truth[key]) continue;
		result[key] = truth[key].map(t => Object.fromEntries(Object.entries(t).map(([role, v]) =>
			[role, v.timing ? { ...v, timing: transform(v.timing) } : v])));
	}
	return result;
}

// Labels, events, notes and categories stay readable. The 64 two-take games fixtures used
// 6.95 MB before encoding numeric columns and about 2.21 MB with their exact decimals restored.
export function serializeFixture(truth) {
	const plain = JSON.stringify(truth) + "\n";
	if (truth.numericStorage === "plain" || Buffer.byteLength(plain) < compressionThreshold) return plain;
	const series = [];
	const compact = mapTimings(truth, t => {
		if (!Array.isArray(t.series)) return t;
		const { series: rows, ...timing } = t;
		const seriesIndex = series.push(rows) - 1;
		return { ...timing, seriesIndex };
	});
	if (series.length) compact.timingSeries = brotliCompressSync(Buffer.from(JSON.stringify(series)), {
		params: { [constants.BROTLI_PARAM_QUALITY]: 5 },
	}).toString("base64");
	const packed = packColumns(truth.columns);
	if (!packed && !series.length) return plain;
	const compressed = JSON.stringify({ ...compact, ...(packed ? { format: 2, ...packed } : {}) }) + "\n";
	return Buffer.byteLength(compressed) < 0.9 * Buffer.byteLength(plain) ? compressed : plain;
}

export function expandFixture(raw) {
	if (Object.hasOwn(raw, "timingSeries")) {
		const { timingSeries, ...stored } = raw;
		const series = JSON.parse(brotliDecompressSync(Buffer.from(timingSeries, "base64"), { maxOutputLength: 256 * 1024 * 1024 }));
		if (!Array.isArray(series)) throw new Error("invalid timing series table");
		raw = mapTimings(stored, t => {
			if (!Object.hasOwn(t, "seriesIndex")) return t;
			const { seriesIndex, ...timing } = t, rows = series[seriesIndex];
			if (!Number.isSafeInteger(seriesIndex) || !Array.isArray(rows) || rows.length !== t.frames ||
				rows.some((r,i) => !Array.isArray(r) || r.length !== 3 || r[0] !== (t.from ?? 1) + i ||
					!Number.isSafeInteger(r[1]) || r[1] < 0 || !Number.isFinite(r[2]) || r[2] <= 0))
				throw new Error("invalid packed PH timing samples");
			return { ...timing, series: rows };
		});
	}
	if (raw.format === 2) {
		const { floatColumns, ...truth } = raw;
		return { ...truth, format, columns: unpackColumns(truth.columns, floatColumns) };
	}
	if (!Object.hasOwn(raw, "gzipNumericColumns")) return raw;
	const { gzipNumericColumns, ...truth } = raw;
	const numeric = JSON.parse(gunzipSync(Buffer.from(gzipNumericColumns, "base64"), { maxOutputLength: 256 * 1024 * 1024 }));
	if (!Array.isArray(numeric) || !numeric.every(numericColumn) || truth.columns.filter(c => c === null).length !== numeric.length)
		throw new Error("invalid compressed numeric truth columns");
	let next = 0;
	truth.columns = truth.columns.map(column => column === null ? numeric[next++] : column);
	return truth;
}

export function readTruth(s, compact = false) {
	const file = truthPath(s);
	if (!fs.existsSync(file)) throw new Error("missing truth");
	const truth = read(file);
	if (![format, 2].includes(truth.format) || truth.studio !== studio || truth.scenarioHash !== s.hash || truth.preludeHash !== preludeHash)
		throw new Error(`stale truth (captured Studio ${truth.studio}, scenario ${truth.scenarioHash?.slice(0, 12)}, prelude ${truth.preludeHash?.slice(0, 12)})`);
	if (!Array.isArray(truth.takes) || truth.takes.length < 2) throw new Error("incomplete truth");
	if (compact && truth.numericStorage !== "plain" && (truth.format !== 2 ||
		[...truth.takes, ...(truth.timingTakes ?? [])].some(t => Object.values(t).some(v => Array.isArray(v.timing?.series))))) {
		const size = fs.statSync(file).size;
		if (size >= compressionThreshold) {
			const text = serializeFixture(expandFixture(truth));
			if (Buffer.byteLength(text) < size) atomic(file, text);
		}
	}
	return expandFixture(truth);
}

export function decode(s, truth, side) {
	const byTrace = new Map();
	return truth.takes.map(take => {
		const { trace, timing } = take[side];
		if (!byTrace.has(trace)) {
			const t = truth.traces[trace], items = new Map();
			for (const [label, kind, start, spans] of t.items) {
				const rows = new Map();
				let frame = start;
				for (const [n, ...indices] of spans) {
					if (!Number.isSafeInteger(n) || n < 1 || frame + n > s.frames + 1) throw new Error("invalid truth span");
					const values = indices.map(i => {
						if (!Number.isSafeInteger(i) || i < 0 || i >= truth.columns.length) throw new Error("invalid truth column index");
						return unpack(truth.columns[i], n);
					});
					for (let i = 0; i < n; i++) rows.set(frame++, values.length ? values.map(col => col[i]) : null);
				}
				if (frame !== s.frames + 1) throw new Error("incomplete truth item");
				items.set(label, { kind, rows });
			}
			byTrace.set(trace, { items, notes: new Map(t.notes), events: new Map(t.events) });
		}
		return { ...byTrace.get(trace), timing };
	});
}

function publish(s, truth) {
	let previous;
	try { previous = readTruth(s); } catch { /* A successful capture can replace missing or stale truth. */ }
	if (previous && truth.captureMode === "timing") truth = { ...previous, timingTakes: timingTakes(truth) };
	else if (previous && timingTakes(previous).length && !timingTakes(truth).length) truth.timingTakes = timingTakes(previous);
	if (previous?.numericStorage === "plain") truth.numericStorage = "plain";
	writeBudgeted(truthPath(s), serializeFixture(truth));
}

export function writeBudgeted(file, text) {
	const total = bytes() - (fs.existsSync(file) ? fs.statSync(file).size : 0) + Buffer.byteLength(text);
	if (total > budget) throw new Error(`expected fixtures need ${total} bytes, budget ${budget}`);
	atomic(file, text);
}

const pendingDirectory = (cache, s, mode) => path.join(cache, studio, s.hash, preludeHash, "pending", mode);

// The native report attests the build and either a healthy shutdown or the later job's
// isolated 623 timeout. Only complete, validated takes from before that timeout survive.
export function keepAcceptedTakes(s, scratch, count, cache, mode, sessionId, recovering = false) {
	if (!cache || !sessionId) return 0;
	const pending = pendingDirectory(cache, s, mode);
	let saved = 0;
	for (let n = 0; n < count; n++) {
		const file = path.join(scratch, s.name, n + ".json");
		if (!fs.existsSync(file)) continue;
		let raw;
		try { raw = read(file); }
		catch (error) {
			if (!recovering) throw error;
			console.error(`Skipping unreadable take ${n + 1} of ${s.name}: ${error.message}`); continue;
		}
		if (raw.mode !== mode) continue;
		if (recovering && (raw.studio !== studio || raw.hash !== s.hash || raw.preludeHash !== preludeHash)) {
			console.error(`Stale take for ${s.name} in ${scratch}; capturing the current source.`);
			continue;
		}
		try { checkedSides(s, raw); }
		catch (error) {
			if (!recovering) throw error;
			console.error(`Skipping incomplete take ${n + 1} of ${s.name}: ${error.message}`); continue;
		}
		raw.takeId ??= digest(JSON.stringify([sessionId, s.name, n]));
		if (!/^[0-9a-f]{64}$/.test(raw.takeId)) throw new Error("invalid take identity");
		const target = path.join(pending, raw.takeId + ".json");
		if (!fs.existsSync(target)) atomic(target, JSON.stringify(raw));
		saved++;
	}
	return saved;
}

export function resumeTakes(s, scratch, count, cache, mode) {
	if (!cache) return 0;
	const pending = pendingDirectory(cache, s, mode);
	if (!fs.existsSync(pending)) return 0;
	const byClock = { frame: [], normal: [] };
	for (const name of fs.readdirSync(pending).sort()) {
		if (!/^[0-9a-f]{64}\.json$/.test(name) || fs.existsSync(path.join(pending, name + ".used"))) continue;
		const raw = read(path.join(pending, name));
		if (raw.mode !== mode || raw.takeId + ".json" !== name) throw new Error("cached take identity differs");
		checkedSides(s, raw);
		byClock[raw.clock === "frame" ? "frame" : "normal"].push(raw);
	}
	const group = byClock.frame.length >= byClock.normal.length ? byClock.frame : byClock.normal;
	const chosen = group.slice(0, count);
	for (const [n, raw] of chosen.entries()) atomic(path.join(scratch, s.name, n + ".json"), JSON.stringify(raw));
	return chosen.length;
}

export function saveCaptures(s, dir, count, cache) {
	const raws = Array.from({ length: count }, (_, i) => read(path.join(dir, s.name, i + ".json")));
	const truth = fixture(s, raws);
	if (cache) {
		const folder = path.join(cache, studio, s.hash, preludeHash, randomUUID());
		for (const [i, raw] of raws.entries()) atomic(path.join(folder, i + ".json"), JSON.stringify(raw));
		atomic(path.join(folder, "complete.json"), JSON.stringify({ count, mode: raws[0].mode ?? "legacy-exclusive" }));
	}
	publish(s, truth);
	if (cache) for (const raw of raws) {
		if (!raw.takeId) continue;
		const file = path.join(pendingDirectory(cache, s, raw.mode), raw.takeId + ".json");
		if (fs.existsSync(file)) atomic(file + ".used", "paired\n");
	}
}

export function restoreCapture(s, count, cache, timing = false, originalTimings) {
	if (!cache) return false;
	const parent = path.join(cache, studio, s.hash, preludeHash);
	if (!fs.existsSync(parent)) return false;
	for (const dir of fs.readdirSync(parent, { withFileTypes: true })) {
		if (!dir.isDirectory()) continue;
		const folder = path.join(parent, dir.name), marker = path.join(folder, "complete.json");
		if (!fs.existsSync(marker)) continue;
		const info = read(marker);
		if (info.count < count || (timing && info.mode === "trace")) continue;
		const raws = Array.from({ length: count }, (_, i) => read(path.join(folder, i + ".json")));
		const truth = fixture(s, raws);
		const measured = timing ? timingTakes(truth) : [];
		if (timing && measured.length < count) continue;
		if (originalTimings && !originalTimings.every((t, i) => Object.entries(t).every(([side, { timing: saved }]) =>
			["wall", "simulated", "frames", "from"].every(key => measured[i]?.[side]?.timing?.[key] === saved[key])))) continue;
		if (timing) truth.captureMode = "timing";
		publish(s, truth);
		return true;
	}
	return false;
}

export function recordedTimings(s, truth, cache) {
	const takes = timingTakes(truth);
	if (takes.length && takes.some(t => Object.values(t).some(v => !v.timing.series)) && restoreCapture(s, takes.length, cache, true, takes))
		return timingTakes(readTruth(s));
	return takes;
}
