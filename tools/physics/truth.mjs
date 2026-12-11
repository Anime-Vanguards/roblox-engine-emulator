import fs from "node:fs";
import fsp from "node:fs/promises";
import path from "node:path";
import { randomUUID } from "node:crypto";
import { brotliCompressSync, brotliDecompressSync, constants, gunzipSync } from "node:zlib";
import { packColumns, unpackColumns } from "./columns.mjs";
import { packRecords, unpackRecords } from "./records.mjs";
import { archiveFormat, ArchiveUnavailable, atomic, descriptor, nextgenRepositoryTarget, objectPath, parseArchivedData, readArchived, repositoryTarget, storeArchived } from "./archive.mjs";
import { isDeepStrictEqual } from "node:util";
import { here, studio, solver, preludeHash, digest } from "./scenario.mjs";
import { checkCadence, createFastItem, parseTrace } from "./trace.mjs";
import { checkWitness } from "./solver.mjs";
import { gatedMembers } from "./security.mjs";
import { measuredPhysicalClock } from "./body-history.mjs";
import { birthMeasurement, creationInventory, isFrameDelta, stepMeasurement, timeResidue } from "./birth.mjs";

// Another solver's truth lives in its own folder, so it never replaces or scores as the legacy truth.
export const expectedRoot = path.join(here, "expected");
export const expectedFor = name => name === "legacy" ? expectedRoot : path.join(expectedRoot, name);
export let expected = expectedFor(solver.name);
export function useExpected(name) { expected = expectedFor(name); }
export const budget = 80_000_000;
const format = 1;
export const truthPath = s => path.join(expected, s.name + ".json");
const read = file => JSON.parse(fs.readFileSync(file, "utf8"));
const negativeZeroLiteral = JSON.rawJSON?.("-0");
// JSON accepts -0, but its default writer emits 0. A column key must distinguish
// the signs just as the stored fixture does, including when a whole column is constant.
function traceJson(value) {
	if (negativeZeroLiteral) return JSON.stringify(value, (_, v) => Object.is(v, -0) ? negativeZeroLiteral : v);
	const ordinary = JSON.stringify(value);
	let token = "__r_engine_negative_zero__";
	while (ordinary.includes(token)) token += "_";
	return JSON.stringify(value, (_, v) => Object.is(v, -0) ? token : v).replaceAll(JSON.stringify(token), "-0");
}
const locations = new WeakMap();
export { atomic };
export const referenceLocation = truth => locations.get(truth) ?? { storage: "repository", coverage: "full" };

export function cacheDirectory() {
	if (process.env.R_ENGINE_PHYSICS_TRUTH_CACHE) return process.env.R_ENGINE_PHYSICS_TRUTH_CACHE;
	return null;
}

export function bytes(dir = expectedRoot) {
	if (!fs.existsSync(dir)) return 0;
	return fs.readdirSync(dir, { withFileTypes: true }).reduce((sum, e) => {
		const file = path.join(dir, e.name);
		return sum + (e.isDirectory() ? bytes(file) : fs.statSync(file).size);
	}, 0);
}

// Each solver's checked-in selection has its own target: legacy fixtures sit at the root of expected/ (including
// legacy groups named nextgen-edge2 and the like), every other solver's in its own folder.
const solverFolder = name => name === "nextgen" || /^nextgen-(enabled|default|disabled)-streaming-/.test(name);
export function solverBytes() {
	if (expected !== expectedRoot) return bytes(expected);
	if (!fs.existsSync(expectedRoot)) return 0;
	return fs.readdirSync(expectedRoot).filter(solverFolder).reduce((sum, name) => sum - bytes(path.join(expectedRoot, name)), bytes(expectedRoot));
}
const selectionTarget = () => expected === expectedRoot ? repositoryTarget : nextgenRepositoryTarget;

export async function bytesAsync(dir = expectedRoot, concurrency = 32) {
	const files = [];
	async function collect(cur) {
		let entries;
		try { entries = await fsp.readdir(cur, { withFileTypes: true }); }
		catch (e) { if (e.code === "ENOENT") return; throw e; }
		const dirs = [];
		for (const e of entries) {
			const file = path.join(cur, e.name);
			if (e.isDirectory()) dirs.push(file);
			else files.push(file);
		}
		if (dirs.length) await Promise.all(dirs.map(collect));
	}
	await collect(dir);
	let total = 0, next = 0;
	const workers = Math.min(concurrency, files.length);
	await Promise.all(Array.from({ length: workers }, async () => {
		while (next < files.length) {
			const i = next++;
			const st = await fsp.stat(files[i]);
			total += st.size;
		}
	}));
	return total;
}

// Numeric columns stay readable in the fixture. A scalar repeats for the whole span;
// [value, count] within a column repeats one value. Columns shared by two takes are kept once.
function pack(values) {
	if (values.every(v => Object.is(v, values[0]))) return values[0];
	const packed = [];
	for (let i = 0; i < values.length;) {
		let end = i + 1;
		while (end < values.length && Object.is(values[end], values[i])) end++;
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
	if (solver.key && solver.key !== solver.name) {
		const evidence = raw.solver;
		if (evidence?.flagFile !== solver.flagFile || !isDeepStrictEqual(evidence.startup, solver.startup))
			throw new Error("Missing or different native startup profile.");
		for (const role of s.context === "server" ? ["server"] : ["server", "client 1"])
			checkWitness(role, evidence.roles?.[role], solver);
	}
	if ((raw.clock && !["frame", "normal", "normal-fallback"].includes(raw.clock)) ||
		(raw.mode && !["trace", "timing"].includes(raw.mode)) || (raw.mode === "timing" && raw.clock && raw.clock !== "normal"))
		throw new Error("invalid capture clock or timing mode");
	const sides = s.context === "loopback" ? ["server", "client"] : [s.context];
	return sides.map(side => {
		const trace = parseTrace(raw.sides[side], s.frames, s.perfFrom);
		if ((raw.mode === "timing" || (!raw.mode && s.tags.has("perf"))) && !trace.timing) throw new Error("missing exclusive performance sample");
		const samples = raw.cadence?.[side];
		const clock = raw.mode || samples ? checkCadence(samples?.dt, samples?.wall, s.frames) : null;
		if (raw.birth) {
			const birth = birthMeasurement(raw.birth[side]);
			if (raw.mode !== "trace" || !raw.clockId || Math.abs(birth.witness.dt - clock.dt[0]) > 1e-7)
				throw new Error("Birth witness differs from the original motion clock.");
		}
		if (raw.mode === "trace" && (raw.clock === "frame" ? clock.dt.some(dt => !isFrameDelta(dt)) : clock.slow))
			throw new Error("incomplete or slow shared PostSimulation cadence");
		return [side, trace, clock];
	});
}

export function fixture(s, captures, horizontalClock = true) {
	if (captures.length < 2) throw new Error("at least two takes are required");
	if (new Set(captures.map(raw => raw.clock === "frame")).size > 1) throw new Error("a truth pair must use the same Studio clock");
	const versions = new Set(captures.flatMap(raw => Object.keys(raw.sides).map(side => raw.birth?.[side]?.version ?? 0)));
	if (versions.size !== 1) throw new Error("A motion pair must have the same physics witness on each take and role.");
	if (!versions.has(0) && captures.some(raw => !raw.nativeSession)) throw new Error("The physics witness needs its native session.");
	const columns = [], byColumn = new Map(), traces = [], byTrace = new Map();
	function column(values) {
		const c = pack(values);
		const key = traceJson(c);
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
			let stepClock;
			const witness = raw.birth?.[side];
			if (witness?.version === 2) {
				const measured = measuredPhysicalClock(witness, s.frames, clock.dt, horizontalClock);
				stepClock = { column: column(measured.ticks.map(n => n ?? -1)), rawSha256: digest(witness.samples),
					held: measured.held.length, unknown: measured.unknown.length, reasons: measured.reasons,
					...(measured.independent ? {independent:measured.independent} : {}),
					...(measured.horizontalOnly.length ? { horizontalFrames: measured.horizontalOnly.length === s.frames ? true : measured.horizontalOnly } : {}),
					callbackColumn: column(measured.dt), halfColumn:column(measured.integrations.map(v=>v?.half ?? -1)),
					coarseColumn:column(measured.integrations.map(v=>v?.coarse ?? -1)), unresolvedStrides:measured.integrations.filter(v=>!v).length };
			}
			const creation = creationInventory(witness?.creations,s.frames);
			return [side, { trace: encode(t), ...(raw.order?.[side] ? { order: {...raw.order[side], session:raw.nativeSession, clockId:raw.clockId} } : {}), ...(raw.solver?.startup ? { startupWitness: raw.solver.roles[side === "server" ? "server" : "client 1"] } : {}), ...(raw.solver?.identity ? { identity: raw.solver.identity } : {}), ...(timing ? { timing } : {}),
				clock: raw.clock ?? "normal", role: raw.roles?.[side] ?? side, ...(raw.clients > 1 ? { clients: raw.clients } : {}),
				...(raw.birth ? { birth: { ...birthMeasurement(raw.birth[side], horizontalClock), clockId: raw.clockId, sessionId: raw.nativeSession } } : {}),
				...(stepClock ? { stepClock } : {}),
				...(creation ? { creation } : {}),
				...(witness?.bodyStates ? {bodyHistory: {version:witness.bodyStates.version, ...(witness.bodyStates.samplePhase ? {samplePhase:witness.bodyStates.samplePhase} : {}), parts:witness.bodyStates.parts, samples:witness.bodyStates.samples, changes:witness.bodyStates.changes, sha256:witness.bodyStates.sha256}} : {}),
				...(raw.clockReason ? { clockReason: raw.clockReason } : {}),
				...(clock ? { cadence: { dtColumn: column(clock.dt), maxDt: Math.max(...clock.dt),
					[raw.clock === "frame" ? "maxGameInterval" : "maxWall"]: Math.max(...clock.wall) } } : {}) }];
		}));
	});
	return { format, studio, ...(solver.flagFile ? { solver: solver.name, ...(captures[0].solver?.startup ? { startup: solver.startup } : {}), build: solver.build, flagFile: solver.flagFile } : {}), scenarioHash: s.hash, preludeHash, ...(captures[0].mode ? { captureMode: captures[0].mode } : {}), columns, traces, takes };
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

export function serializeFullFixture(truth) {
	const cols = packColumns(truth.columns, true);
	const series = [], bySeries = new Map();
	const result = mapTimings(truth, timing => {
		if (!Array.isArray(timing.series)) return timing;
		const { series: rows, ...rest } = timing;
		const key = traceJson(rows);
		if (!bySeries.has(key)) { bySeries.set(key, series.length); series.push(rows); }
		return { ...rest, seriesIndex: bySeries.get(key) };
	});
	const { traces, ...metadata } = result;
	const encoded = { ...metadata, format: 3, ...(cols ?? {}), ...(traces ? packRecords(traces) : {}) };
	const creation = shareCreationTables(encoded.takes);
	if (creation) Object.assign(encoded, creation);
	if (series.length) encoded.timingSeries = brotliCompressSync(Buffer.from(traceJson(series)), {
		params: { [constants.BROTLI_PARAM_QUALITY]: 11 },
	}).toString("base64");
	return traceJson(binaryAsText(encoded) ?? encoded) + "\n";
}
export const serializeFixture = serializeFullFixture;

// A full fixture's packed binary fields are lowercase base32 text, not base64: one run of lowercase letters and digits
// cannot spell a capitalised word or a whole word between separators, which base64's mixed case and + and / can,
// so a scene's packed takes never read as a name (the export's publish gate scans every checked-in file as text).
const binaryFields = ["floatColumns", "records", "timingSeries", "gzipNumericColumns"];
const base32Alphabet = "abcdefghijklmnopqrstuvwxyz234567";

export function base32(bytes) {
	let out = "", bits = 0, value = 0;
	for (const byte of bytes) {
		value = (value << 8) | byte; bits += 8;
		while (bits >= 5) { out += base32Alphabet[(value >>> (bits - 5)) & 31]; bits -= 5; }
		value &= (1 << bits) - 1;
	}
	if (bits) out += base32Alphabet[(value << (5 - bits)) & 31];
	return out;
}

// A digit per character code (255: not a base32 digit); a fixture's packed fields are tens of megabytes of text.
const base32Digits = new Uint8Array(128).fill(255);
for (let i = 0; i < base32Alphabet.length; i++) base32Digits[base32Alphabet.charCodeAt(i)] = i;

export function fromBase32(text) {
	const bytes = Buffer.alloc(Math.floor(text.length * 5 / 8));
	let bits = 0, value = 0, n = 0;
	for (let i = 0; i < text.length; i++) {
		const code = text.charCodeAt(i), digit = code < 128 ? base32Digits[code] : 255;
		if (digit === 255) throw new Error("invalid base32 text in a packed fixture field");
		value = (value << 5) | digit; bits += 5;
		if (bits >= 8) { bytes[n++] = (value >>> (bits - 8)) & 255; bits -= 8; }
		value &= (1 << bits) - 1;
	}
	if (value !== 0 || n !== bytes.length) throw new Error("invalid base32 text in a packed fixture field");
	return bytes;
}

function binaryAsText(encoded) {
	const present = binaryFields.filter(field => typeof encoded[field] === "string");
	if (!present.length || encoded.textEncoding) return null;
	const converted = { ...encoded, textEncoding: "base32" };
	for (const field of present) converted[field] = base32(Buffer.from(encoded[field], "base64"));
	return converted;
}

function binaryFromText(raw) {
	const { textEncoding, ...rest } = raw;
	if (textEncoding !== "base32") throw new Error("Unsupported packed fixture text encoding " + textEncoding + ". Update the runner.");
	for (const field of binaryFields) if (typeof rest[field] === "string") rest[field] = fromBase32(rest[field]).toString("base64");
	return rest;
}

// Every take records its creation table [strings, times, rows], and a scene's takes nearly always share the strings
// and rows (only the times differ). A full fixture stores each distinct strings or rows list once, in creationParts,
// and a take's table names them by index: [stringsIndex, times, rowsIndex].
function shareCreationTables(takes) {
	if (!Array.isArray(takes)) return null;
	const parts = [], byKey = new Map();
	const index = list => {
		const key = traceJson(list);
		if (!byKey.has(key)) { byKey.set(key, parts.length); parts.push(list); }
		return byKey.get(key);
	};
	const shared = takes.map(take => mapCreationTables(take, ([strings, times, rows]) => [index(strings), times, index(rows)]));
	return parts.length ? { takes: shared, creationParts: parts } : null;
}

function mapCreationTables(take, transform) {
	if (!take || typeof take !== "object" || Array.isArray(take)) return take;
	return Object.fromEntries(Object.entries(take).map(([side, value]) => {
		const table = value?.creation?.table;
		if (!Array.isArray(table) || table.length !== 3) return [side, value];
		return [side, { ...value, creation: { ...value.creation, table: transform(table) } }];
	}));
}

function expandCreationTables(raw) {
	const { creationParts: parts, ...rest } = raw;
	if (!Array.isArray(parts) || !Array.isArray(rest.takes)) throw new Error("invalid shared creation tables");
	const part = (i, check) => {
		if (!Number.isSafeInteger(i) || i < 0 || i >= parts.length || !check(parts[i])) throw new Error("invalid shared creation table index");
		return parts[i];
	};
	const takes = rest.takes.map(take => mapCreationTables(take, ([strings, times, rows]) =>
		[part(strings, p => Array.isArray(p) && p.every(x => typeof x === "string")), times, part(rows, p => Array.isArray(p) && p.every(Array.isArray))]));
	return { ...rest, takes };
}

export function expandFixture(raw) {
	if (raw.wireStorage === "decimal") {
		const { wireStorage, ...data } = raw;
		raw = data;
	}
	if (Object.hasOwn(raw, "textEncoding")) raw = binaryFromText(raw);
	if (raw.format === 3 && Object.hasOwn(raw, "creationParts")) raw = expandCreationTables(raw);
	if (raw.format === 3) {
		const { strings, records, ...remaining } = raw;
		raw = { ...remaining, format: remaining.floatColumns ? 2 : 1, ...(records ? { traces: unpackRecords(strings, records) } : {}) };
	}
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

// r-engine plays a clients=2 scene with a second player: truth from a session of one client would score against another world.
export function checkTruthClients(s, truth) {
	if ((s.clients ?? 1) > 1 && !truth.takes.every(take => Object.values(take).every(role => role.clients === s.clients)))
		throw new Error(`truth recorded without the scene's ${s.clients} clients; capture it again`);
}

function finalizeTruth(s, rawTruth, archivedBuf, archivedFile, compact = false) {
	let truth = rawTruth;
	if (![format, 2, 3, archiveFormat].includes(truth.format)) throw new Error("Unsupported physics reference format. Update the runner.");
	if (truth.studio !== studio || truth.scenarioHash !== s.hash || truth.preludeHash !== preludeHash)
		throw new Error(`stale truth (captured Studio ${truth.studio}, scenario ${truth.scenarioHash?.slice(0, 12)}, prelude ${truth.preludeHash?.slice(0, 12)})`);
	const location = truth.format === archiveFormat ? { storage: "local archive", coverage: "full", sha256: truth.sha256 } : { storage: "repository", coverage: "full" };
	const manifest = truth.format === archiveFormat ? truth : null;
	if (manifest) {
		if (archivedBuf !== undefined) {
			if (archivedBuf === null) throw new ArchiveUnavailable(manifest);
			truth = parseArchivedData(manifest, archivedBuf, archivedFile);
		} else {
			truth = readArchived(manifest);
		}
	}
	if (!Array.isArray(truth.takes) || truth.takes.length < 2) throw new Error("incomplete truth");
	checkTruthClients(s, truth);
	const expanded = expandFixture(truth);
	if (manifest?.scoringClass) expanded.scoringClass = manifest.scoringClass;
	if (manifest?.updatedTiming) expanded.timingTakes = timingFromManifest(manifest).timingTakes;
	if (compact && truth.format < 3 && truth.numericStorage !== "plain" && !truth.wireStorage) writeFixture(s, expanded);
	locations.set(expanded, location);
	return expanded;
}

export function readTruth(s, compact = false) {
	const file = truthPath(s);
	let text;
	try { text = fs.readFileSync(file, "utf8"); }
	catch (error) { if (error.code === "ENOENT") throw new Error("missing truth"); throw error; }
	return finalizeTruth(s, JSON.parse(text), undefined, undefined, compact);
}

export async function prefetchTruths(items, concurrency = 32) {
	const entries = new Map();
	const archiveReqs = [];
	let next = 0;
	const workers = Math.min(concurrency, items.length);
	await Promise.all(Array.from({ length: workers }, async () => {
		while (next < items.length) {
			const s = items[next++];
			const file = truthPath(s);
			try {
				const text = await fsp.readFile(file, "utf8");
				const parsed = JSON.parse(text);
				const hash = digest(text);
				const entry = { raw: parsed, hash, hashLF: text.includes("\r") ? digest(text.replace(/\r\n/g,"\n")) : hash,
					archivedBuf: undefined, archivedFile: undefined, archivedErr: null };
				entries.set(s.name, entry);
				if (parsed.format === archiveFormat && parsed.studio === studio && parsed.scenarioHash === s.hash && parsed.preludeHash === preludeHash &&
					typeof parsed.sha256 === "string" && /^[0-9a-f]{64}$/.test(parsed.sha256) &&
					Number.isSafeInteger(parsed.bytes) && parsed.bytes >= 1 && Number.isSafeInteger(parsed.count) && parsed.count >= 2) {
					archiveReqs.push({ entry, file: objectPath(parsed.sha256) });
				}
			} catch (error) {
				if (error.code === "ENOENT") entries.set(s.name, { missing: true });
				else entries.set(s.name, { readErr: error });
			}
		}
	}));
	if (archiveReqs.length) {
		let aNext = 0;
		const aWorkers = Math.min(concurrency, archiveReqs.length);
		await Promise.all(Array.from({ length: aWorkers }, async () => {
			while (aNext < archiveReqs.length) {
				const req = archiveReqs[aNext++];
				req.entry.archivedFile = req.file;
				try {
					req.entry.archivedBuf = await fsp.readFile(req.file);
				} catch (error) {
					if (error.code === "ENOENT") req.entry.archivedBuf = null;
					else req.entry.archivedErr = error;
				}
			}
		}));
	}
	return entries;
}

export function readPrefetchedTruth(s, prefetched) {
	if (!prefetched) return readTruth(s);
	const entry = prefetched.get(s.name);
	if (!entry) return readTruth(s);
	if (entry.missing) throw new Error("missing truth");
	if (entry.readErr) throw entry.readErr;
	if (entry.archivedErr) throw entry.archivedErr;
	return finalizeTruth(s, entry.raw, entry.archivedBuf, entry.archivedFile, false);
}

export function readPrefetchedTimingTruth(s, prefetched) {
	const entry = prefetched?.get(s.name);
	if (entry && !entry.missing && !entry.readErr && entry.raw?.format === archiveFormat && entry.archivedBuf === null) {
		return timingFromManifest(entry.raw);
	}
	return readTimingTruth(s);
}

function portableTiming(takes) {
	if (!takes.length) return undefined;
	const data = JSON.parse(serializeFixture({ format: 1, columns: [], timingTakes: takes }));
	return { data, sha256: digest(traceJson(data)) };
}

function timingFromManifest(manifest) {
	if (manifest.timing && digest(traceJson(manifest.timing.data)) !== manifest.timing.sha256) throw new Error("Corrupt portable physics timings");
	const timings = manifest.timing ? expandFixture(manifest.timing.data).timingTakes : [];
	if (!Array.isArray(timings) || (manifest.updatedTiming && timings.length < 2)) throw new Error("invalid portable physics timings");
	return { studio: manifest.studio, scenarioHash: manifest.scenarioHash, preludeHash: manifest.preludeHash, takes: [], timingTakes: timings };
}

export function readTimingTruth(s) {
	try { return readTruth(s); }
	catch (error) {
		if (!(error instanceof ArchiveUnavailable)) throw error;
		return timingFromManifest(read(truthPath(s)));
	}
}

function unpackIntoF64(column, n, f64, frameStart, colOffset) {
	if (!Array.isArray(column)) {
		let idx = frameStart * 13 + colOffset;
		for (let i = 0; i < n; i++, idx += 13) f64[idx] = column;
		return;
	}
	let written = 0;
	let idx = frameStart * 13 + colOffset;
	for (let c = 0; c < column.length; c++) {
		const item = column[c];
		if (Array.isArray(item)) {
			const count = item[1];
			if (!Number.isSafeInteger(count) || count < 1 || count > n - written) throw new Error("invalid repeated truth column");
			const val = item[0];
			for (let i = 0; i < count; i++, idx += 13) f64[idx] = val;
			written += count;
		} else {
			if (written >= n) throw new Error("truth column length differs from its span");
			f64[idx] = item;
			idx += 13;
			written++;
		}
	}
	if (written !== n) throw new Error("truth column length differs from its span");
}

// Older timing captures stored the frame series beside the original per-take aggregate.
// A later exclusive measurement can occupy the same slot. Match the recording before
// using its simulated clock for this motion.
function originalSeries(record, truth, side, index) {
	const timing = record.timing;
	if (!timing || timing.series) return timing?.series;
	const matches = (truth.timingTakes ?? []).map(t => t[side]).filter(v => v?.timing?.series &&
		(v.role ?? side) === (record.role ?? side) && (v.clock ?? "normal") === (record.clock ?? "normal") &&
		Object.entries(timing).every(([k, value]) => isDeepStrictEqual(v.timing[k], value)));
	const saved = truth.timingTakes?.[index]?.[side];
	if (matches.includes(saved) && matches.every(v => isDeepStrictEqual(v.timing.series, saved.timing.series))) return saved.timing.series;
}

function motionClock(s, truth, side, index, cache) {
	const record = truth.takes[index][side];
	if (record.stepClock) {
		const { column, held, unknown, reasons } = record.stepClock;
		if (!Number.isSafeInteger(column) || column < 0 || column >= truth.columns.length) throw new Error("Invalid physical step column.");
		const ticks = unpack(truth.columns[column],s.frames);
		if (!ticks.every(n => Number.isSafeInteger(n) && n >= -1) ||
			ticks.filter(n => n === 0).length !== held || ticks.filter(n => n === -1).length !== unknown)
			throw new Error("Physical step counts differ from the stored witness.");
		const result = {source:"measured fine steps",ticks:ticks.map(n => n === -1 ? null : n),reasons};
		if (record.stepClock.halfColumn != null) {
			const series = key => {
				const i=record.stepClock[key];
				if (!Number.isSafeInteger(i) || i<0 || i>=truth.columns.length) throw new Error("Invalid integration clock column.");
				return unpack(truth.columns[i],s.frames);
			};
			const half=series("halfColumn"), coarse=series("coarseColumn");
			result.dt=series("callbackColumn");
			result.integrations=ticks.map((n,i)=>{
				const h=half[i], c=coarse[i], f=n-2*h-4*c;
				if (h===-1 && c===-1) return null;
				if (!Number.isSafeInteger(h) || !Number.isSafeInteger(c) || Math.min(h,c,f) < 0)
					throw new Error("Integration counts differ from the measured physical clock.");
				return {fine:f,half:h,coarse:c,count:f+h+c};
			});
			if (result.integrations.filter(v=>!v).length!==record.stepClock.unresolvedStrides ||
				result.dt.some(dt=>!Number.isFinite(dt) || dt<=0)) throw new Error("Incomplete integration clock.");
		} else if (record.cadence) result.dt=unpack(truth.columns[record.cadence.dtColumn],s.frames);
		if (record.stepClock.independent) result.independent = record.stepClock.independent;
		const horizontal = record.stepClock.horizontalFrames;
		if (cache && reasons?.["gravity and translation clocks disagree"]) {
			const witness = recordedStepWitness(s,record,side,index,cache);
			const updated = witness && measuredPhysicalClock(witness,s.frames,result.dt);
			// Fixtures written before the rate-increase rule (birth.mjs) left those frames unknown.
			// Use the raw witness only where it reproduces every step the fixture resolved.
			if (updated && result.ticks.every((n,i) => n === null || n === updated.ticks[i])) {
				const { horizontalFrames, ...rest } = result;
				return {...rest,ticks:updated.ticks,integrations:updated.integrations,reasons:updated.reasons,
					...(updated.horizontalOnly.length ? {horizontalFrames:updated.horizontalOnly} : {}),
					...(updated.independent ? {independent:updated.independent} : {})};
			}
		}
		if (horizontal) {
			result.horizontalFrames = horizontal === true ? Array.from({length:s.frames}, (_,i)=>i+1) : horizontal;
			if (!Array.isArray(result.horizontalFrames) || result.horizontalFrames.some((ph,i,list) =>
				!Number.isInteger(ph) || ph <= (list[i-1] ?? 0) || ph>s.frames || result.ticks[ph-1] == null))
				throw new Error("Invalid horizontal witness frame list.");
		} else if (cache && reasons?.["zero or changing gravity"]) {
			const witness = recordedStepWitness(s,record,side,index,cache);
			if (witness) {
				const updated = stepMeasurement(witness,s.frames,result.dt);
				return {...result,ticks:updated.ticks,integrations:updated.integrations,reasons:updated.reasons,horizontalFrames:updated.horizontalOnly};
			}
		}
		return result;
	}
	if (record.cadence) {
		const { dtColumn } = record.cadence;
		if (!Number.isSafeInteger(dtColumn) || dtColumn < 0 || dtColumn >= truth.columns.length) throw new Error("invalid motion cadence column");
		const dt = unpack(truth.columns[dtColumn], s.frames);
		if (record.clock === "frame") {
			if (!dt.every(isFrameDelta)) throw new Error(s.name + ": frame clock conflicts with its recorded simulated steps. Recapture this scenario.");
			return { source: "verified frame clock", dt };
		}
		return { source: "PostSimulation", dt };
	}
	if (record.clock === "frame") return { source: "verified frame clock" };
	const series = originalSeries(record, truth, side, index);
	if (series?.length === s.frames && series.every((row, i) => row[0] === i + 1))
		return { source: record.timing.series ? "motion timing" : "matched motion timing", dt: series.map(row => row[2]) };
	return { source: "unavailable" };
}

// Historical compact clocks retained the SHA of every sample and both birth endpoints.
// A fixture's takes can come from several sessions (one per creation residue), so
// any numbered take of a complete session may hold the original witness.
let rawWitnessRead = false;
function recordedStepWitness(s, record, side, index, cache) {
	rawWitnessRead = true;
	const parent = path.join(cache, studio, s.hash, preludeHash);
	if (!fs.existsSync(parent)) return null;
	for (const entry of fs.readdirSync(parent, {withFileTypes:true})) {
		if (!entry.isDirectory()) continue;
		const dir = path.join(parent, entry.name);
		if (!fs.existsSync(path.join(dir,"complete.json"))) continue;
		const numbered = fs.readdirSync(dir).filter(f => /^\d+\.json$/.test(f)).map(f => parseInt(f, 10));
		for (const take of numbered.sort((a,b) => (a !== index) - (b !== index) || a - b)) {
			const raw = read(path.join(dir,take+".json"));
			const witness = raw.birth?.[side];
			if (raw.hash !== s.hash || raw.studio !== studio || raw.preludeHash !== preludeHash ||
				raw.clockId !== record.birth?.clockId || raw.nativeSession !== record.birth?.sessionId ||
				!witness?.samples || digest(witness.samples) !== record.stepClock.rawSha256) continue;
			if (isDeepStrictEqual(birthMeasurement(witness).witness,record.birth.witness)) return witness;
		}
	}
	return null;
}
// memo (truth-slab.mjs, optional): step clocks measured from raw witnesses on an earlier board, under a key that pins
// everything they depend on. A clock decode() measures from a raw witness is handed to it.
function memoClock(s, truth, side, index, cache, memo) {
	if (!memo || !cache) return motionClock(s, truth, side, index, cache);
	const known = memo.get(side, index);
	if (known !== undefined) return known;
	rawWitnessRead = false;
	const clock = motionClock(s, truth, side, index, cache);
	if (rawWitnessRead) memo.set(side, index, clock);
	return clock;
}

export function decode(s, truth, side, clockCache, memo = null) {
	const byTrace = new Map();
	const colCountTotal = truth.columns.length;
	return truth.takes.map((take, index) => {
		const { trace, timing } = take[side];
		if (!byTrace.has(trace)) {
			const t = truth.traces[trace], items = new Map();
			for (const [label, kind, start, spans] of t.items) {
				if ((kind === "f" || kind === "h") && Number.isSafeInteger(start) && start >= 0 && start <= s.frames) {
					const { item, backing } = createFastItem(kind, s.frames, start);
					const state = backing.state;
					let frame = start;
					let fallback = false;
					for (let si = 0; si < spans.length; si++) {
						const span = spans[si];
						const n = span[0];
						if (!Number.isSafeInteger(n) || n < 1 || frame + n > s.frames + 1) throw new Error("invalid truth span");
						const width = span.length - 1;
						if (width === 0) {
							state.fill(1, frame, frame + n);
							frame += n;
							backing.count += n;
						} else if (kind === "f" && width === 13) {
							const f64 = backing.f64;
							for (let k = 0; k < 13; k++) {
								const ci = span[k + 1];
								if (!Number.isSafeInteger(ci) || ci < 0 || ci >= colCountTotal) throw new Error("invalid truth column index");
								unpackIntoF64(truth.columns[ci], n, f64, frame, k);
							}
							state.fill(2, frame, frame + n);
							frame += n;
							backing.count += n;
						} else if (kind === "h") {
							const cols = new Array(width);
							for (let k = 0; k < width; k++) {
								const ci = span[k + 1];
								if (!Number.isSafeInteger(ci) || ci < 0 || ci >= colCountTotal) throw new Error("invalid truth column index");
								cols[k] = unpack(truth.columns[ci], n);
							}
							const hRows = backing.hRows;
							for (let i = 0; i < n; i++) {
								const row = new Array(width);
								for (let k = 0; k < width; k++) row[k] = cols[k][i];
								hRows[frame + i] = row;
							}
							state.fill(2, frame, frame + n);
							frame += n;
							backing.count += n;
						} else {
							fallback = true;
							break;
						}
					}
					if (!fallback) {
						if (frame !== s.frames + 1) throw new Error("incomplete truth item");
						items.set(label, item);
						continue;
					}
				}
				const rows = new Map();
				let frame = start;
				for (const [n, ...indices] of spans) {
					if (!Number.isSafeInteger(n) || n < 1 || frame + n > s.frames + 1) throw new Error("invalid truth span");
					const values = indices.map(i => {
						if (!Number.isSafeInteger(i) || i < 0 || i >= colCountTotal) throw new Error("invalid truth column index");
						return unpack(truth.columns[i], n);
					});
					for (let i = 0; i < n; i++) rows.set(frame++, values.length ? values.map(col => col[i]) : null);
				}
				if (frame !== s.frames + 1) throw new Error("incomplete truth item");
				items.set(label, { kind, rows });
			}
			byTrace.set(trace, { items, notes: new Map(t.notes), events: new Map(t.events) });
		}
		return { ...byTrace.get(trace), timing, motionClock: memoClock(s, truth, side, index, clockCache, memo) };
	});
}

function publish(s, truth) {
	let previous;
	try { previous = readTruth(s); }
	catch (error) {
		if (error instanceof ArchiveUnavailable) {
			const manifest = read(truthPath(s));
			if (truth.captureMode === "timing") {
				writeBudgeted(truthPath(s), traceJson({ ...manifest, timing: portableTiming(timingTakes(truth)), updatedTiming: true }) + "\n");
				return;
			}
			previous = timingFromManifest(manifest);
		} else if (error.message !== "missing truth" && !error.message.startsWith("stale truth")) throw error;
	}
	if (previous && truth.captureMode === "timing") truth = { ...previous, timingTakes: timingTakes(truth) };
	else if (previous && timingTakes(previous).length && !timingTakes(truth).length) truth.timingTakes = timingTakes(previous);
	if (previous?.scoringClass) truth.scoringClass = previous.scoringClass;
	if (previous?.numericStorage === "plain") truth.numericStorage = "plain";
	writeFixture(s, truth);
}

let protectedCache;
function protectedNames() {
	const root = solver.name === "legacy" ? here : path.join(here, solver.key);
	const paths = ["known.json", "scoreboard.json"].map(f => path.join(root, f));
	const signature = root + "|" + paths.map(p => { const s = fs.statSync(p, { throwIfNoEntry: false }); return s && [s.size, s.mtimeMs]; }).join("|");
	if (protectedCache?.signature === signature) return protectedCache.names;
	const known = fs.existsSync(paths[0]) ? read(paths[0]).matched : [];
	const rows = fs.existsSync(paths[1]) ? read(paths[1]).rows : [];
	const names = new Set([...known, ...rows.filter(r => ["exact", "within-spread"].includes(r.status) && r.timeCoverage !== "partial").map(r => r.name)]);
	protectedCache = { signature, names };
	return names;
}

function prepareFixture(s, truth, decimal = false) {
	const full = serializeFullFixture(truth);
	if (!isDeepStrictEqual(expandFixture(JSON.parse(full)), truth)) throw new Error(s.name + ": lossless fixture verification failed");
	const manifest = descriptor(truth, full);
	if (truth.scoringClass) manifest.scoringClass = truth.scoringClass;
	storeArchived(manifest, full);
	const timings = timingTakes(truth);
	if (timings.length) manifest.timing = portableTiming(timings);
	const inline = decimal ? traceJson({ ...truth, wireStorage: "decimal" }) + "\n" :
		truth.numericStorage === "plain" ? traceJson(truth) + "\n" : full;
	const external = traceJson(manifest) + "\n";
	return { s, inline, external, extra: Buffer.byteLength(inline) - Buffer.byteLength(external),
		required: decimal || s.name.startsWith("seed/") || protectedNames().has(s.name), timed: timings.length > 0 };
}

function writeFixture(s, truth) {
	const file = truthPath(s);
	const prior = fs.existsSync(file) && read(file);
	const entry = prepareFixture(s, truth, prior?.wireStorage === "decimal");
	const remaining = selectionTarget() - solverBytes() + (prior ? fs.statSync(file).size : 0);
	// A fixture goes in the repository whenever it fits under the solver's target; only one that does not keeps a
	// reference to its archived object, which CI and the public page cannot read. (Until 2026-12-05 only a fixture that
	// added at most 12 KB went in, and nothing re-packed later, so 478 NextGen scenes stayed archive-only.)
	const inline = entry.required || Buffer.byteLength(entry.inline) <= remaining;
	writeBudgeted(file, inline ? entry.inline : entry.external);
}

export function protectFixture(s) {
	const file = truthPath(s);
	if (!fs.existsSync(file) || read(file).format !== archiveFormat) return;
	const entry = prepareFixture(s, readTruth(s));
	writeBudgeted(file, entry.inline);
}

export function compactCorpus(items, decimalNames = new Set()) {
	const before = bytes(), entries = [], target = selectionTarget();
	let projected = solverBytes();
	for (const s of items) {
		const file = truthPath(s);
		if (!fs.existsSync(file)) continue;
		const original = fs.readFileSync(file);
		const decimal = decimalNames.has(s.name) || JSON.parse(original).wireStorage === "decimal";
		const entry = prepareFixture(s, readTruth(s), decimal);
		entries.push({ ...entry, original: digest(original), oldBytes: original.length });
		projected += Buffer.byteLength(entry.external) - original.length;
	}
	const selected = new Set(), groups = new Set();
	const smaller = [...entries].sort((a,b) => a.extra - b.extra || a.s.name.localeCompare(b.s.name, "en"));
	function include(entry, required = false) {
		if (selected.has(entry) || (!required && projected + entry.extra > target)) return;
		selected.add(entry); projected += entry.extra; groups.add(entry.s.name.split("/")[0]);
	}
	for (const entry of smaller.filter(e => e.required)) include(entry, true);
	for (const entry of smaller) if (!groups.has(entry.s.name.split("/")[0])) include(entry);
	for (const entry of smaller.filter(e => e.timed)) include(entry);
	// The NextGen selection takes each group's next smallest scene in turn, so every group's bar on the parity page
	// counts several scenes. (The legacy selection keeps its smallest-first order, so its checked-in set stays put.)
	if (expected !== expectedRoot) {
		const queues = new Map();
		for (const entry of smaller) {
			const group = entry.s.name.split("/")[0];
			if (!queues.has(group)) queues.set(group, []);
			queues.get(group).push(entry);
		}
		for (let added = true; added;) {
			added = false;
			for (const queue of queues.values()) {
				while (queue.length && selected.has(queue[0])) queue.shift();
				if (!queue.length || projected + queue[0].extra > target) continue;
				include(queue.shift());
				added = true;
			}
		}
	}
	for (const entry of smaller) include(entry);
	if (before - solverBytes() + projected > budget) throw new Error("Protected reference fixtures exceed the repository budget");
	for (const entry of entries) if (digest(fs.readFileSync(truthPath(entry.s))) !== entry.original) throw new Error(entry.s.name + " changed during compaction. Run compact again.");
	for (const entry of entries) entry.output = selected.has(entry) ? entry.inline : entry.external;
	// Shrink first so an interrupted conversion never temporarily doubles the repository budget.
	entries.sort((a,b) => (Buffer.byteLength(a.output) - a.oldBytes) - (Buffer.byteLength(b.output) - b.oldBytes));
	for (const e of entries) if (digest(e.output) !== e.original) atomic(truthPath(e.s), e.output);
	return { before, after: bytes(), bundled: selected.size, archived: entries.length - selected.size, total: entries.length };
}

export function writeBudgeted(file, text) {
	const total = bytes() - (fs.existsSync(file) ? fs.statSync(file).size : 0) + Buffer.byteLength(text);
	if (total > budget) throw new Error(`expected fixtures need ${total} bytes, budget ${budget}`);
	atomic(file, text);
}

const pendingDirectory = (cache, s, mode) => path.join(cache, studio, s.hash, preludeHash, "pending", mode);

// The native report attests the build and either a healthy shutdown or the later job's
// isolated 623 timeout. Only complete, validated takes from before that timeout survive.
function readTake(file) {
	const bytes = fs.readFileSync(file);
	const raw = JSON.parse(bytes);
	if (raw.order) {
		const sha = digest(bytes);
		for (const order of Object.values(raw.order)) order.packetSha256 ??= sha;
	}
	return raw;
}

export function keepAcceptedTakes(s, scratch, count, cache, mode, sessionId, recovering = false) {
	if (!cache || !sessionId) return 0;
	const pending = pendingDirectory(cache, s, mode);
	let saved = 0;
	for (let n = 0; n < count; n++) {
		const file = path.join(scratch, s.name, n + ".json");
		if (!fs.existsSync(file)) continue;
		let raw;
		try { raw = readTake(file); }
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
		if ((raw.birth || raw.order) && !raw.nativeSession && !raw.takeId) raw.nativeSession = sessionId;
		raw.takeId ??= digest(JSON.stringify([sessionId, s.name, n]));
		if (!/^[0-9a-f]{64}$/.test(raw.takeId)) throw new Error("invalid take identity");
		const target = path.join(pending, raw.takeId + ".json");
		if (!fs.existsSync(target)) atomic(target, traceJson(raw));
		saved++;
	}
	return saved;
}

export function resumeTakes(s, scratch, count, cache, mode, requireBirth = false, requiredResidue) {
	if (!cache) return 0;
	const pending = pendingDirectory(cache, s, mode);
	if (!fs.existsSync(pending)) return 0;
	const byClock = { frame: [], normal: [] };
	for (const name of fs.readdirSync(pending).sort()) {
		if (!/^[0-9a-f]{64}\.json$/.test(name) || fs.existsSync(path.join(pending, name + ".used"))) continue;
		const raw = read(path.join(pending, name));
		if (requireBirth ? !raw.nativeSession || !Object.values(raw.birth ?? {}).length ||
			!Object.values(raw.birth).every(w => w.sampleFormat === 2 && w.samples && w.creations && w.bodyStates?.sha256 && Boolean(w.independentClock)===(requireBirth==="independent") && timeResidue(w.sceneDgt)!=null &&
				(requiredResidue==null || timeResidue(w.sceneDgt)===requiredResidue)) : Boolean(raw.birth)) continue;
		if (raw.mode !== mode || raw.takeId + ".json" !== name) throw new Error("cached take identity differs");
		checkedSides(s, raw);
		byClock[raw.clock === "frame" ? "frame" : "normal"].push(raw);
	}
	const group = byClock.frame.length >= byClock.normal.length ? byClock.frame : byClock.normal;
	const chosen = group.slice(0, count);
	for (const [n, raw] of chosen.entries()) atomic(path.join(scratch, s.name, n + ".json"), traceJson(raw));
	return chosen.length;
}

export function saveCaptures(s, dir, count, cache) {
	const raws = Array.from({ length: count }, (_, i) => readTake(path.join(dir, s.name, i + ".json")));
	for (const raw of raws) {
		if ((!raw.birth && !raw.order) || raw.nativeSession) continue;
		const native = read(path.join(dir, "session", "native-result.json"));
		if (raw.takeId || !native.success || !native.sessionId) throw new Error("The birth witness lacks an attested native session.");
		raw.nativeSession = native.sessionId;
	}
	const truth = fixture(s, raws);
	if (cache) {
		const folder = path.join(cache, studio, s.hash, preludeHash, randomUUID());
		for (const [i, raw] of raws.entries()) atomic(path.join(folder, i + ".json"), traceJson(raw));
		atomic(path.join(folder, "complete.json"), JSON.stringify({ count, mode: raws[0].mode ?? "legacy-exclusive" }));
	}
	publish(s, truth);
	if (cache) for (const raw of raws) {
		if (!raw.takeId) continue;
		const file = path.join(pendingDirectory(cache, s, raw.mode), raw.takeId + ".json");
		if (fs.existsSync(file)) atomic(file + ".used", "paired\n");
	}
}

function* cachedCaptures(s, count, cache, timing, compareLegacyClock = false) {
	if (!cache) return;
	const parent = path.join(cache, studio, s.hash, preludeHash);
	if (!fs.existsSync(parent)) return;
	for (const dir of fs.readdirSync(parent, { withFileTypes: true })) {
		if (!dir.isDirectory()) continue;
		const folder = path.join(parent, dir.name), marker = path.join(folder, "complete.json");
		if (!fs.existsSync(marker)) continue;
		const info = read(marker);
		if (info.count < count || (timing && info.mode === "trace")) continue;
		const raws = Array.from({ length: count }, (_, i) => read(path.join(folder, i + ".json")));
		const current = fixture(s, raws);
		if (compareLegacyClock && current.takes.some(t => Object.values(t).some(v => v.stepClock?.horizontalFrames || v.birth?.horizontalBirthTicks != null)))
			yield {current, previous:fixture(s,raws,false)};
		else yield current;
	}
}

const witnessedTakes = (truth, requireBirth) => truth.takes.every(t => Object.values(t).every(v => v.birth?.sessionId &&
	v.birth.witness.sampleFormat===2 && v.creation && v.stepClock && v.bodyHistory && Boolean(v.birth.witness.independentClock)===(requireBirth==="independent")));

// The newest complete witnessed take set in the raw cache whose scene was created at this residue on every role.
export function cachedResidueTakes(s, count, cache, residue, requireBirth = true) {
	return cachedResidueSessions(s, count, cache, residue, requireBirth, 1)[0] ?? null;
}

// Up to `sessions` such take sets, newest first, each from another native session. With two or more cold sessions
// per residue the scorer can settle a scene whose takes split (cold-exact or cold-spread instead of "branch
// unconfirmed"); one set per residue is the default.
const residueSessions = new Map();
// A take's creation residue on each side that played it, joined with "/": "2" for a server scene, "2/1" for a
// loopback server at residue 2 and its client at 1. Null when a side has no residue on record.
export function residueKey(sides, raw) {
	const residues = sides.map(side => timeResidue(raw.birth?.[side]?.sceneDgt));
	return residues.some(r => r == null) ? null : residues.join("/");
}

export const coldFirst = order => order?.ordinal === 0 && order.previousSource === null;

// `residue` is a residueKey: a number for one side, or "server/client" such as "2/1" for a loopback scene.
export function cachedResidueSessions(s, count, cache, residue, requireBirth = true, sessions = 1) {
	const key = [s.name, s.hash, studio, count, residue, requireBirth, sessions].join("|");
	if (residueSessions.has(key)) return residueSessions.get(key);
	const parent = path.join(cache, studio, s.hash, preludeHash);
	if (!fs.existsSync(parent)) return [];
	const sides = s.context === "loopback" ? ["server", "client"] : [s.context];
	const folders = fs.readdirSync(parent, { withFileTypes: true }).filter(d => d.isDirectory() && d.name !== "pending")
		.map(d => ({ folder: path.join(parent, d.name), marker: path.join(parent, d.name, "complete.json") }))
		.filter(f => fs.existsSync(f.marker)).map(f => ({ ...f, time: fs.statSync(f.marker).mtimeMs })).sort((a, b) => b.time - a.time);
	const sets = [], seen = new Set();
	for (const { folder, marker } of folders) {
		const info = read(marker);
		if (info.count < count || info.mode !== "trace") continue;
		const raws = Array.from({ length: count }, (_, i) => read(path.join(folder, i + ".json")));
		if (!raws.every(raw => raw.nativeSession && residueKey(sides, raw) === String(residue))) continue;
		if (raws.some(raw => seen.has(raw.nativeSession))) continue;
		// --sessions N counts cold sessions the way the scorer does (branch-scoring.mjs): the set's first take is
		// the session's first run of anything on every side. A set recorded before takes kept their order, or one
		// that ran after a different scene, is skipped and a fresh session is captured instead.
		// Only NextGen captures record take order (capture.mjs), so only there.
		if (sessions > 1 && solver.name === "nextgen" && !sides.every(side => coldFirst(raws[0].order?.[side]))) continue;
		// A scene that uses a member gated for game scripts keeps only takes from a session at the capture's identity.
		if (solver.flagFile && gatedMembers(s.text).length && !raws.every(raw => raw.solver?.identity === solver.identity)) continue;
		try { if (!witnessedTakes(fixture(s, raws), requireBirth)) continue; }
		catch { continue; }
		sets.push(raws);
		for (const raw of raws) seen.add(raw.nativeSession);
		if (sets.length === sessions) break;
	}
	// Only a full answer is kept: a capture still adding sessions asks again.
	if (sets.length === sessions) residueSessions.set(key, sets);
	return sets;
}

// One fixture from take sets recorded in different sessions, such as one pair per creation residue.
export function publishCaptures(s, raws) {
	publish(s, fixture(s, raws));
}

export function restoreCapture(s, count, cache, timing = false, originalTimings, requireBirth = false) {
	let matching = null;
	for (const truth of cachedCaptures(s, count, cache, timing)) {
		if (!timing && (requireBirth ? !witnessedTakes(truth, requireBirth) : truth.takes.some(t=>Object.values(t).some(v=>v.birth)))) continue;
		const measured = timing ? timingTakes(truth) : [];
		if (timing && measured.length < count) continue;
		if (originalTimings) {
			if (!originalTimings.every((t, i) => Object.entries(t).every(([side, { timing: saved }]) =>
				Object.entries(saved).every(([k,v]) => isDeepStrictEqual(measured[i]?.[side]?.timing?.[k],v))))) continue;
			// A legacy aggregate cannot uniquely identify two different PH series.
			if (matching && !isDeepStrictEqual(matching, measured)) return false;
			matching = measured;
			continue;
		}
		if (timing) truth.captureMode = "timing";
		publish(s, truth);
		return true;
	}
	return matching || false;
}

// Column indices may change when a formerly shared +0/-0 column splits. Compare
// the observations at their original frames, including each take's cadence and role.
function motionObservations(s, truth) {
	const roles = s.context === "loopback" ? ["server", "client"] : [s.context];
	return [truth.captureMode ?? null, ...roles.map(side => decode(s, truth, side).map((trace, i) => {
		const { trace: index, cadence, ...metadata } = truth.takes[i][side];
		metadata.clock ??= "normal";
		metadata.role ??= side;
		const series = originalSeries(truth.takes[i][side], truth, side, i);
		if (metadata.timing && !metadata.timing.series && series) metadata.timing = { ...metadata.timing, series };
		if (cadence) {
			const { dtColumn, ...limits } = cadence;
			metadata.cadence = { ...limits, dt: unpack(truth.columns[dtColumn], s.frames) };
		}
		if (metadata.stepClock) {
			const {column,halfColumn,coarseColumn,callbackColumn,...rest}=metadata.stepClock;
			metadata.stepClock={...rest,ticks:trace.motionClock.ticks,integrations:trace.motionClock.integrations,dt:trace.motionClock.dt};
		}
		const items = [...trace.items].map(([label, item]) => [label, item.kind, [...item.rows]]);
		return [metadata, items, [...trace.notes], [...trace.events]];
	}))];
}

export function matchingRecording(s, prior, candidates) {
	const original = motionObservations(s, prior);
	// Older fixture writers emitted both signs of zero as JSON 0.
	const unsigned = observations => JSON.parse(JSON.stringify(observations));
	const expected = unsigned(original);
	let matched, measured, upgraded = false;
	for (const candidate of candidates) {
		const current = candidate.current ?? candidate;
		const observations = motionObservations(s, candidate.previous ?? current);
		if (!isDeepStrictEqual(expected, unsigned(observations))) continue;
		if (matched && !isDeepStrictEqual(measured, observations))
			throw new Error(s.name + ": more than one raw recording matches the stored values with different zero signs. Select the original recording cache.");
		matched = current;
		measured = observations;
		upgraded = Boolean(candidate.previous);
	}
	if (!matched) throw new Error(s.name + ": no raw take set matches the stored roles, frames, events and cadence. Set R_ENGINE_PHYSICS_TRUTH_CACHE to the original recording cache.");
	return !upgraded && isDeepStrictEqual(measured, original) ? null : matched;
}

// A NextGen fixture's takes come from several sessions, so it is never rebuilt from one raw recording. Where decoding
// its physical step clock reads a raw witness from the take cache (clocks that disagree, or changing gravity), the
// clock that witness gives is stored in the fixture itself, so a checkout without the cache (CI) decodes the same clock.
// The witness is the one the fixture pinned (rawSha256, clock and session ids); every decoded clock is checked before
// the fixture is written. Returns the number of take roles whose clock was stored.
export function storeMeasuredClocks(s, cache) {
	if (!cache) throw new Error("Set R_ENGINE_PHYSICS_TRUTH_CACHE to the raw recording cache.");
	const truth = readTruth(s);
	const columns = [...truth.columns], byColumn = new Map(columns.map((c, i) => [traceJson(c), i]));
	const column = values => {
		const c = pack(values), key = traceJson(c);
		if (!byColumn.has(key)) { byColumn.set(key, columns.length); columns.push(c); }
		return byColumn.get(key);
	};
	const measured = truth.takes.map((take, i) => Object.fromEntries(Object.entries(take).map(([side]) => [side, motionClock(s, truth, side, i, cache)])));
	let stored = 0;
	const takes = truth.takes.map((take, i) => Object.fromEntries(Object.entries(take).map(([side, record]) => {
		const clock = measured[i][side];
		if (!record.stepClock || isDeepStrictEqual(motionClock(s, truth, side, i, null), clock)) return [side, record];
		if (!clock.dt || !clock.integrations) throw new Error(`${s.name}: take ${i + 1} ${side}: the measured clock has no callback or integration series to store.`);
		const { column: _ticks, halfColumn: _half, coarseColumn: _coarse, callbackColumn: _dt, horizontalFrames: _h, independent: _i, held: _held,
			unknown: _unknown, reasons: _reasons, unresolvedStrides: _strides, ...pinned } = record.stepClock;
		const horizontal = clock.horizontalFrames;
		const everyFrame = Array.isArray(horizontal) && horizontal.length === s.frames && horizontal.every((ph, k) => ph === k + 1);
		stored++;
		return [side, { ...record, stepClock: { ...pinned, column: column(clock.ticks.map(n => n ?? -1)),
			held: clock.ticks.filter(n => n === 0).length, unknown: clock.ticks.filter(n => n == null).length, reasons: clock.reasons,
			...(clock.independent ? { independent: clock.independent } : {}),
			...(horizontal ? { horizontalFrames: everyFrame ? true : horizontal } : {}),
			callbackColumn: column(clock.dt), halfColumn: column(clock.integrations.map(v => v?.half ?? -1)),
			coarseColumn: column(clock.integrations.map(v => v?.coarse ?? -1)), unresolvedStrides: clock.integrations.filter(v => !v).length } }];
	})));
	if (!stored) return 0;
	const next = { ...truth, columns, takes };
	const check = (decoded, what) => decoded.takes.forEach((take, i) => Object.keys(take).forEach(side => {
		if (!isDeepStrictEqual(motionClock(s, decoded, side, i, null), measured[i][side]))
			throw new Error(`${s.name}: take ${i + 1} ${side}: ${what} does not decode to the clock its raw witness gives. Nothing was written.`);
	}));
	check(next, "the stored clock");
	writeFixture(s, next);
	check(readTruth(s), "the written fixture (restore it with git)");
	return stored;
}

export function restoreStoredCapture(s, cache, count) {
	let prior;
	try { prior = readTruth(s); }
	catch (error) {
		if (error.message !== "missing truth") throw error;
		if (restoreCapture(s, count, cache)) return true;
		throw new Error(s.name + ": no complete recording in R_ENGINE_PHYSICS_TRUTH_CACHE for this source and Studio version");
	}
	const legacy = prior.takes.some(t => Object.values(t).some(v => !v.stepClock?.horizontalFrames &&
		(v.stepClock?.reasons?.["zero or changing gravity"] || (v.birth?.witness.ph0.g === 0 && v.birth?.horizontalBirthTicks == null))));
	const matched = matchingRecording(s, prior, cachedCaptures(s, prior.takes.length, cache, false, legacy));
	if (!matched) return false;
	const takes = prior.takes.map((take, i) => Object.fromEntries(Object.entries(take).map(([side, old]) => {
		const measured = matched.takes[i][side];
		return [side, { ...old, ...measured, trace: measured.trace,
			...(old.cadence ? { cadence: { ...old.cadence, dtColumn: measured.cadence.dtColumn } } : {}) }];
	})));
	writeFixture(s, { ...prior, columns: matched.columns, traces: matched.traces, takes });
	return true;
}

export function recordedTimings(s, truth, cache) {
	const takes = timingTakes(truth);
	if (takes.length && takes.some(t => Object.values(t).some(v => !v.timing.series))) return restoreCapture(s, takes.length, cache, true, takes) || takes;
	return takes;
}
