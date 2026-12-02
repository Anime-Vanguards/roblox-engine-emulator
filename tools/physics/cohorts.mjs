import fs from "node:fs";
import path from "node:path";
import { brotliCompressSync, brotliDecompressSync, constants } from "node:zlib";
import { isDeepStrictEqual } from "node:util";
import { attestedSession } from "./capture.mjs";
import { digest, preludeHash, studio } from "./scenario.mjs";
import { parseTrace } from "./trace.mjs";
import { expected, writeBudgeted } from "./truth.mjs";

const filename = s => path.join(expected, s.name + ".timing.json");
const read = f => JSON.parse(fs.readFileSync(f, "utf8"));

function packEvidence(data) {
	const samples = [];
	const roles = Object.fromEntries(Object.entries(data.roles).map(([role, takes]) => [role, takes.map(t => {
		const { series, ...identity } = t;
		return { ...identity, seriesIndex: samples.push(series) - 1 };
	})]));
	const timingSeries = brotliCompressSync(Buffer.from(JSON.stringify(samples)), { params: { [constants.BROTLI_PARAM_QUALITY]: 11 } }).toString("base64");
	return { ...data, format: 2, roles, timingSeries };
}

function expandEvidence(stored) {
	if (stored.format !== 2) return stored;
	const { timingSeries, ...metadata } = stored;
	const samples = JSON.parse(brotliDecompressSync(Buffer.from(timingSeries, "base64"), { maxOutputLength: 64 * 1024 * 1024 }));
	let count = 0;
	const roles = Object.fromEntries(Object.entries(metadata.roles).map(([role,takes]) => [role,takes.map(t => {
		const { seriesIndex, ...identity } = t;
		if (seriesIndex !== count++ || !Array.isArray(samples[seriesIndex])) throw new Error("invalid recorded cohort series");
		return { ...identity, series: samples[seriesIndex] };
	})]));
	if (samples.length !== count) throw new Error("unused recorded cohort series");
	return { ...metadata, format: 1, roles };
}

export function compactCohorts(s) {
	const data = cohortEvidence(s);
	if (!data) return;
	const encoded = packEvidence(data);
	if (!isDeepStrictEqual(expandEvidence(encoded), data)) throw new Error("cohort timing conversion changed a take");
	writeBudgeted(filename(s), JSON.stringify(encoded) + "\n");
}

export function cohortEvidence(s) {
	const file = filename(s);
	if (!fs.existsSync(file)) return null;
	const data = expandEvidence(read(file));
	if (data.format !== 1 || data.studio !== studio || data.scenarioHash !== s.hash || data.scoringPreludeHash !== preludeHash)
		throw new Error("stale cohort timing evidence for " + s.name);
	if (!/^[0-9a-f]{64}$/.test(data.sourceHash) || !/^[0-9a-f]{64}$/.test(data.measurementPreludeHash) ||
		!data.cohorts?.length || !data.roles?.[s.context]?.length) throw new Error("incomplete cohort timing evidence for " + s.name);
	let previous = 0;
	for (const c of data.cohorts) {
		if (!Number.isSafeInteger(c.first) || !Number.isSafeInteger(c.last) || c.first <= previous || c.last < c.first || c.last > s.frames)
			throw new Error("invalid recorded cohort bounds for " + s.name);
		previous = c.last;
	}
	for (const [side, takes] of Object.entries(data.roles)) {
		if (!["server", "client"].includes(side) || takes.length < 2 || new Set(takes.map(t => t.session)).size !== takes.length)
			throw new Error("incomplete independent timing takes for " + side);
		for (const t of takes) {
			if (t.role !== side || t.clock !== "normal") throw new Error("invalid clock or role in cohort timing evidence");
			for (const c of data.cohorts) windowRate(t.series, c.first, c.last);
		}
	}
	return data;
}

// Each cost note contains the cohort, workload, one-based sample, simulated dt and phase seconds.
// The remaining numbers are optional Studio counters. The PH row supplies the recorded frame.
function measuredWindows(trace, frames) {
	const parsed = parseTrace(trace, frames), notes = parsed.notes.get("cost") ?? [];
	const series = [], cohorts = [];
	for (const { frame, value } of notes) {
		const [index, workload, sample, dt, wall] = value.split(" ").map(Number);
		if (!Number.isSafeInteger(index) || !Number.isFinite(workload) || !Number.isSafeInteger(sample) || dt <= 0 ||
			!Number.isFinite(dt) || !Number.isFinite(wall) || wall < 0 || !Number.isSafeInteger(Math.round(wall * 1e9)))
			throw new Error("invalid recorded cohort sample at PH frame " + frame);
		if (index === cohorts.length + 1 && sample === 1 && (!series.length || frame > series.at(-1)[0])) {
			cohorts.push({ index, label: String(workload), first: frame, last: frame, witness: "witness-" + index });
		} else {
			const c = cohorts.at(-1);
			if (!c || index !== c.index || String(workload) !== c.label || frame !== c.last + 1 || sample !== frame - c.first + 1)
				throw new Error("missing or repeated cohort sample at PH frame " + frame);
			c.last = frame;
		}
		series.push([frame, Math.round(wall * 1e9), dt]);
	}
	if (!series.length) throw new Error("the recording contains no cost notes");
	parsed.notes.delete("cost");
	return { series, cohorts, observations: Object.fromEntries(parsed.notes) };
}

export function importCohorts(s, manifestFile) {
	const manifest = read(manifestFile), base = path.dirname(path.resolve(manifestFile));
	const local = f => path.resolve(base, f);
	if (manifest.scenario !== s.name || manifest.scenarioHash !== s.hash) throw new Error("timing import and scenario keys differ");
	const sourceHash = digest(fs.readFileSync(local(manifest.instrumentedSource)));
	const result = { format: 1, studio, scenarioHash: s.hash, scoringPreludeHash: preludeHash, sourceHash, unit: manifest.unit ?? "", roles: {} };
	for (const [role, recording] of Object.entries(manifest.roles)) {
		if (!["server", "client"].includes(role) || recording.takes.length < 2) throw new Error("supply at least two native takes per timing role");
		const inputs = read(local(recording.inputs));
		if (inputs.sides !== role || !inputs.entries.some(entry => entry.sha256 === sourceHash && entry.count === s.frames) ||
			!/^[a-f0-9]{64}$/.test(inputs.preludeSHA256)) throw new Error("timing source, prelude or role differs from the original capture manifest");
		result.measurementPreludeHash ??= inputs.preludeSHA256;
		if (result.measurementPreludeHash !== inputs.preludeSHA256) throw new Error("timing takes use different measurement preludes");
		const sessions = new Set(), takes = [];
		for (const capture of recording.takes) {
			const report = local(capture.native);
			const native = attestedSession(path.dirname(report), undefined, report);
			if (fs.realpathSync(native.studioExe) !== fs.realpathSync(inputs.version)) throw new Error("native executable differs from the original recording manifest");
			if (sessions.has(native.sessionId)) throw new Error("duplicate native cohort session");
			sessions.add(native.sessionId);
			const raw = fs.readFileSync(local(capture.trace), "utf8").replace(/\r\n/g, "\n").trimEnd();
			const { series, cohorts, observations } = measuredWindows(raw, s.frames);
			result.cohorts ??= cohorts;
			if (JSON.stringify(result.cohorts) !== JSON.stringify(cohorts)) throw new Error("timing takes disagree on cohort frames or workloads");
			takes.push({ clock: "normal", role, session: native.sessionId, traceHash: digest(raw), series, observations });
		}
		result.roles[role] = takes;
	}
	if (!result.roles[s.context]) throw new Error("missing timing evidence for the scenario's role");
	writeBudgeted(filename(s), JSON.stringify(packEvidence(result)) + "\n");
	return result;
}

export function windowRate(series, first, last) {
	const rows = series?.filter(([frame]) => frame >= first && frame <= last);
	if (!rows || rows.length !== last - first + 1) throw new Error(`missing PH timing frames ${first}–${last}`);
	let ns = 0, dt = 0;
	for (const [i, [frame, wallNs, simulated]] of rows.entries()) {
		if (frame !== first + i || !Number.isSafeInteger(wallNs) || wallNs < 0 || !Number.isFinite(simulated) || simulated <= 0)
			throw new Error("invalid timing series at PH frame " + frame);
		ns += wallNs;
		dt += simulated;
	}
	return { wallNs: ns, dt, msPerSecond: ns / 1e6 / dt };
}
