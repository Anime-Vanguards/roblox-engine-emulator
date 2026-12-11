// scoreboard.index.json: a small sidecar beside each scoreboard.json written by run.mjs, so a reader that needs only
// each row's verdict (regressions.mjs, the merge train's gates, the paired solver board) reads a few hundred kilobytes
// instead of parsing the whole board. scoreboard.json itself is unchanged, byte for byte.
//
// { version: 1, scoreboard: { size, mtimeMs, sha256 }, build, solver, studio, scoreVersion, flagFile, startup, scope, totals,
//   rows: [{ name, context, status, error, first, max, final, spread, bitExact, timeCoverage, matchesBranchB,
//            branchUnconfirmed, scoringClass, missing, fixture, source, rowSha256, offset, length,
//            referenceSha256, referenceCoverage, remoteBand, groups }] }
// Every value is what JSON gives back from the row in scoreboard.json; offset and length are the row's bytes in it.
// referenceSha256, referenceCoverage, remoteBand and groups (the row's birth-phase groups as regressions.mjs compares
// them) let regressions.mjs and solver-boards.mjs work from the index alone.
//
// An index is used only when its version is 1 and the scoreboard beside it still has the size and modification time
// it recorded; anything else reads scoreboard.json as before. Kill switch for readers: AV_REGRESSIONS_INDEX=0
// (AV_BOARD_FAST=0 also stops run.mjs writing it).
import fs from "node:fs";
import path from "node:path";
import { createHash, randomUUID } from "node:crypto";
import { fileURLToPath } from "node:url";

export const INDEX_VERSION = 1;

export function indexOff(env = process.env) {
	if (env.AV_BOARD_FAST === "0") return "AV_BOARD_FAST=0";
	if (env.AV_REGRESSIONS_INDEX === "0") return "AV_REGRESSIONS_INDEX=0";
	return null;
}

// The sidecar of a scoreboard file: scoreboard.json -> scoreboard.index.json, legacy.json -> legacy.index.json.
export function indexPath(file) {
	return /\.json$/i.test(file) ? file.replace(/\.json$/i, ".index.json") : file + ".index.json";
}

// A row's expected-file hash with line endings normalised to LF, so a board scored on a CRLF checkout and one scored on
// an LF checkout agree. Rows record it as `fixture`; rows from before this rule recorded the checkout's bytes as
// `fixture` and, on a CRLF checkout, the LF hash as `fixtureLF`. Compare fixtures only through this.
export const fixtureKey = row => row?.fixtureLF ?? row?.fixture ?? null;

// A row's index entry, from the row as JSON gives it back.
export function indexEntry(row) {
	const entry = {};
	for (const key of ["name", "context", "status", "error", "first", "max", "final", "spread", "bitExact", "timeCoverage", "matchesBranchB",
		"branchUnconfirmed", "scoringClass", "missing", "source"]) if (row[key] !== undefined) entry[key] = row[key];
	if (row.fixture !== undefined) entry.fixture = fixtureKey(row);
	if (row.reference?.sha256 !== undefined) entry.referenceSha256 = row.reference.sha256;
	if (row.reference?.coverage !== undefined) entry.referenceCoverage = row.reference.coverage;
	if (row.remoteBand) entry.remoteBand = { ...(row.remoteBand.status !== undefined ? { status: row.remoteBand.status } : {}) };
	// (regressions.mjs reads a group's peak position and rotation only)
	entry.groups = [...rowGroups(row)].map(([key, g]) => [key, { ...g, max: g.max == null ? g.max : Object.fromEntries(["position", "rotation"].filter(q => Object.hasOwn(g.max, q)).map(q => [q, g.max[q]])) }]);
	return entry;
}

// Written after the scoreboard: written = { sha256, size, spans } from the row store, entries in the board's row order.
export function writeIndex(file, report, written, entries) {
	const stat = fs.statSync(file);
	if (stat.size !== written.size) throw new Error("the scoreboard changed while its index was written");
	const header = JSON.parse(JSON.stringify({ build: report.build, solver: report.solver, studio: report.studio, scoreVersion: report.scoreVersion,
		flagFile: report.flagFile, startup: report.startup, scope: report.scope, totals: report.totals }));
	const index = { version: INDEX_VERSION, scoreboard: { size: stat.size, mtimeMs: stat.mtimeMs, sha256: written.sha256 }, ...header,
		rows: entries.map(({ entry, sha256 }, i) => ({ ...entry, rowSha256: sha256, offset: written.spans[i][0], length: written.spans[i][1] })) };
	const target = indexPath(file), temp = target + "." + randomUUID() + ".tmp";
	fs.writeFileSync(temp, JSON.stringify(index) + "\n");
	fs.renameSync(temp, target);
	return target;
}

// The index of a scoreboard file (or board directory), or null when there is none or it no longer matches the board.
export function readIndex(fileOrDir, env = process.env) {
	if (indexOff(env)) return null;
	try {
		const file = fs.statSync(fileOrDir).isDirectory() ? path.join(fileOrDir, "scoreboard.json") : fileOrDir;
		const index = JSON.parse(fs.readFileSync(indexPath(file), "utf8"));
		if (index?.version !== INDEX_VERSION || !Array.isArray(index.rows)) return null;
		const stat = fs.statSync(file);
		if (stat.size !== index.scoreboard?.size || stat.mtimeMs !== index.scoreboard?.mtimeMs) return null;
		return index;
	} catch { return null; }
}

// Index rows as rows regressions() can compare: the fields it reads, and the row's groups already worked out.
export function comparableRows(index) {
	return index.rows.map(e => ({ name: e.name, source: e.source, status: e.status, error: e.error, timeCoverage: e.timeCoverage, first: e.first, max: e.max,
		...(e.referenceSha256 !== undefined || e.referenceCoverage !== undefined ? { reference: { sha256: e.referenceSha256, coverage: e.referenceCoverage } } : {}),
		...(e.remoteBand ? { remoteBand: e.remoteBand } : {}), matchesBranchB: e.matchesBranchB, branchUnconfirmed: e.branchUnconfirmed, fixture: e.fixture,
		[rowGroups.known]: e.groups }));
}

// A row's birth-phase groups as regressions.mjs compares them: per side, world phase, ticks and schedule, each with its
// alignment method, coverage, scored span, first divergent frame and peaks.
export function rowGroups(row) {
	const out = new Map();
	const entry = (result, fallback) => ({ method: result?.alignment?.method ?? null, coverage: result?.alignment?.coverage ?? fallback?.timeCoverage ?? null,
		seconds: result?.alignment?.commonSeconds, lastFrame: result?.alignment?.lastGridFrame, first: result?.first?.frame ?? null, max: result?.max ?? fallback?.max });
	for (const [side, data] of Object.entries(row.sides ?? {})) {
		const groups = data?.birthPhase?.groups?.filter(g => g.result) ?? [];
		if (groups.length) for (const g of groups) out.set(`${side} ${g.worldPhase} ${g.ticks} ${g.scheduleKey ?? ""}`, entry(g.result));
		else out.set(side, entry(data, row));
	}
	if (!out.size) out.set("row", entry({ first: row.first, max: row.max }, row));
	return out;
}

rowGroups.known = Symbol.for("r-engine.physics.rowGroups");


// The index of a board written without one (before run.mjs wrote them): every row is checked against the board's own
// bytes before the index is written.
export function indexBoard(file) {
	const buf = fs.readFileSync(file);
	const report = JSON.parse(buf.toString("utf8"));
	const head = Buffer.from('"rows":[');
	let offset = buf.indexOf(head);
	if (offset < 0 || !Array.isArray(report.rows)) throw new Error(file + " has no rows");
	offset += head.length;
	const spans = [], entries = [];
	for (const row of report.rows) {
		const bytes = Buffer.from(JSON.stringify(row), "utf8");
		if (!buf.subarray(offset, offset + bytes.length).equals(bytes)) throw new Error(`${file}: row ${row.name} is not where the board's layout puts it`);
		spans.push([offset, bytes.length]);
		entries.push({ entry: indexEntry(row), sha256: createHash("sha256").update(bytes).digest("hex") });
		offset += bytes.length + 1;
	}
	return writeIndex(file, report, { size: buf.length, sha256: createHash("sha256").update(buf).digest("hex"), spans }, entries);
}

// node tools/physics/board-index.mjs <scoreboard.json>...: writes each board's scoreboard.index.json.
if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
	for (const file of process.argv.slice(2)) console.log(indexBoard(fs.statSync(file).isDirectory() ? path.join(file, "scoreboard.json") : file));
}
