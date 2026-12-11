// One content-addressed store for everything a board may reuse: scored rows (score-cache.mjs) and the step clocks
// truth decoding derives from raw capture witnesses (truth.mjs). Each value is zstd-compressed (with its frame
// checksum) into one SQLite database, so a board reads with an indexed lookup and writes all its new values in one
// transaction, instead of one JSON file per row. The store keeps at most AV_SCORE_PACK_MAX_BYTES of compressed values
// (2 GB by default), dropping the least recently used first.
//
// Several boards share the database at once (a writer, or a reader during another's write, waits up to 60 s). Any failure to open,
// read or write (a corrupt file, a locked database past the wait, an old Node without node:sqlite) turns the store off
// for the rest of the run: the board scores from scratch, which is always correct. Kill switch: AV_SCORE_PACK=0
// (AV_BOARD_FAST=0 turns it off with the other board speedups).
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { createRequire } from "node:module";
import { constants, zstdCompressSync, zstdDecompressSync } from "node:zlib";

const require = createRequire(import.meta.url);
const SCHEMA = 1;
const defaultCap = 2_000_000_000;
// A value read again within this long keeps its "used" stamp: a warm board that reads every row writes nothing.
const touchAfterMs = 6 * 3600_000;

export function packOff(env = process.env) {
	if (env.AV_BOARD_FAST === "0") return "AV_BOARD_FAST=0";
	if (env.AV_SCORE_PACK === "0") return "AV_SCORE_PACK=0";
	if (typeof zstdCompressSync !== "function") return "no zstd in this Node";
	return null;
}

export function packDirectory(env = process.env) {
	if (env.AV_SCORE_PACK_DIR) return env.AV_SCORE_PACK_DIR;
	return path.join(os.homedir(), ".cache", "r-engine-physics-pack");
}

const compress = buf => zstdCompressSync(buf, { params: { [constants.ZSTD_c_compressionLevel]: 3, [constants.ZSTD_c_checksumFlag]: 1 } });

// The store for this process, opened on first use. null when it is off or could not be opened.
let opened, warned = false;
export function scorePack(env = process.env) {
	if (opened !== undefined) return opened;
	opened = null;
	if (packOff(env)) return null;
	try { opened = openPack(packDirectory(env), Number(env.AV_SCORE_PACK_MAX_BYTES) || defaultCap); }
	catch (error) { disable(error); }
	return opened;
}

function disable(error) {
	if (!warned) console.error(`Board store off for this run (${error.message.split("\n")[0]}); scoring without it.`);
	warned = true;
	try { opened?.close(); } catch {}
	opened = null;
}

export function openPack(dir, cap = defaultCap) {
	const { DatabaseSync } = require("node:sqlite");
	fs.mkdirSync(dir, { recursive: true });
	const db = new DatabaseSync(path.join(dir, "pack.sqlite"));
	db.exec("PRAGMA busy_timeout = 60000");
	// (auto_vacuum only takes effect before the first table exists)
	db.exec("PRAGMA auto_vacuum = INCREMENTAL");
	// (a rollback journal: a board's new rows reach the file once, where a write-ahead log writes them twice, to the log and
	// then to the file; a board writes once, at its end, so readers wait at most that long)
	// (a store another board has open in write-ahead-log mode stays in it: switching needs the file to itself, and either
	// mode is correct)
	try { db.exec("PRAGMA journal_mode = DELETE"); } catch {}
	db.exec("PRAGMA synchronous = NORMAL");
	db.exec(`CREATE TABLE IF NOT EXISTS meta (name TEXT PRIMARY KEY, value TEXT NOT NULL)`);
	db.exec(`CREATE TABLE IF NOT EXISTS entries (key TEXT PRIMARY KEY, ns TEXT NOT NULL, data BLOB NOT NULL, size INTEGER NOT NULL, used INTEGER NOT NULL)`);
	db.exec(`CREATE INDEX IF NOT EXISTS entries_used ON entries (used)`);
	const schema = db.prepare("SELECT value FROM meta WHERE name = 'schema'").get()?.value;
	if (schema == null) db.prepare("INSERT OR IGNORE INTO meta (name, value) VALUES ('schema', ?)").run(String(SCHEMA));
	else if (Number(schema) !== SCHEMA) throw new Error(`store schema ${schema}, this runner reads ${SCHEMA}`);
	const select = db.prepare("SELECT data, used FROM entries WHERE key = ?");
	const insert = db.prepare("INSERT OR REPLACE INTO entries (key, ns, data, size, used) VALUES (?, ?, ?, ?, ?)");
	const touch = db.prepare("UPDATE entries SET used = ? WHERE key = ?");
	const total = db.prepare("SELECT COALESCE(SUM(size), 0) AS bytes FROM entries");
	const oldest = db.prepare("SELECT key, size FROM entries ORDER BY used LIMIT 512");
	const remove = db.prepare("DELETE FROM entries WHERE key = ?");
	const pending = new Map(), touched = new Set();
	let reading = false;
	const store = {
		dir,
		// The stored bytes for a key, or null. A value that fails its checksum or decompression is treated as absent.
		get(key) {
			if (!key) return null;
			const queued = pending.get(key);
			if (queued) return queued.raw;
			try {
				const row = select.get(key);
				if (!row) return null;
				if (Date.now() - Number(row.used) > touchAfterMs) touched.add(key);
				return zstdDecompressSync(row.data);
			} catch (error) {
				if (/SQLITE_(CORRUPT|NOTADB|IOERR)/.test(error.code ?? error.message)) { disable(error); }
				return null;
			}
		},
		// Queued until flush(), so a board's new values go in with one transaction.
		// fn() with its lookups in one read transaction (one lock and one change check for all of them, not one each).
		// Keep fn short: a board writing meanwhile waits for it.
		read(fn) {
			if (reading) return fn();
			let begun = false;
			try { db.exec("BEGIN"); begun = true; } catch {}
			reading = true;
			try { return fn(); }
			finally { reading = false; if (begun) try { db.exec("COMMIT"); } catch {} }
		},
		put(ns, key, raw) {
			if (!key) return;
			pending.set(key, { ns, raw: Buffer.isBuffer(raw) ? raw : Buffer.from(raw) });
		},
		pendingCount: () => pending.size,
		flush() {
			if (!pending.size && !touched.size) return;
			const now = Date.now();
			const items = [...pending].map(([key, { ns, raw }]) => [key, ns, compress(raw)]);
			db.exec("BEGIN IMMEDIATE");
			try {
				for (const [key, ns, data] of items) insert.run(key, ns, data, data.length, now);
				for (const key of touched) if (!pending.has(key)) touch.run(now, key);
				let bytes = Number(total.get().bytes), removed = 0;
				// Least recently used first, down to 90 % of the cap, so a full store does not evict on every board.
				while (bytes > cap) {
					const victims = oldest.all();
					if (!victims.length) break;
					for (const v of victims) { remove.run(v.key); removed++; bytes -= Number(v.size); if (bytes <= cap * 0.9) break; }
				}
				db.exec("COMMIT");
				pending.clear(); touched.clear();
				if (removed) try { db.exec("PRAGMA incremental_vacuum(4096)"); } catch {}
			} catch (error) { try { db.exec("ROLLBACK"); } catch {} throw error; }
		},
		stats() {
			const row = db.prepare("SELECT COUNT(*) AS n, COALESCE(SUM(size), 0) AS bytes FROM entries").get();
			return { entries: Number(row.n), bytes: Number(row.bytes) };
		},
		close() { try { db.close(); } catch {} },
	};
	return store;
}

// A scored row in the store (score-cache.mjs keys): its row-store parts (row-file.mjs rowMemory: compressed bytes,
// meta, fields other than sides and clocks) and the key its perf field followed (perfAfter, null: first), so a row that
// gets a timing on a later board writes it where a freshly scored row would have.
export function putRow(pack, key, { frame, meta, fields }, perfAfter) {
	const head = Buffer.from(JSON.stringify({ meta, fields, perfAfter }), "utf8");
	const length = Buffer.alloc(4);
	length.writeUInt32LE(head.length);
	pack.put("row", "row:" + key, Buffer.concat([length, head, frame]));
}

export function getRow(pack, key) {
	if (!pack || !key) return null;
	const raw = pack.get("row:" + key);
	if (!raw || raw.length < 4) return null;
	try {
		const n = raw.readUInt32LE(0);
		const { meta, fields, perfAfter } = JSON.parse(raw.toString("utf8", 4, 4 + n));
		if (!meta?.sha256 || !Array.isArray(meta.keys) || !Array.isArray(meta.detail) || !fields) return null;
		return { meta, fields, perfAfter, frame: raw.subarray(4 + n) };
	} catch { return null; }
}

// Flushes the process's store (a board calls this once at the end); a failure turns it off and is reported once.
export function flushPack() {
	if (!opened) return;
	try { opened.flush(); } catch (error) { disable(error); }
}
