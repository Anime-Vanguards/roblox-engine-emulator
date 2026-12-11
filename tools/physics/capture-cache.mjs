// Content-addressed cache for Roblox Studio simulator captures (physics raw takes, --solver-trace logs, parity probes,
// and cost-parity runs). Every entry is zstd-compressed with a frame checksum in one SQLite database with a 2 GB LRU
// cap (AV_CAPTURE_CACHE_MAX_BYTES overrides; AV_CAPTURE_CACHE_DIR overrides the folder; AV_CAPTURE_CACHE=0 turns it off).
//
// Fail-closed: if any required key input is missing or unresolved, captureKey() returns null and nothing is read or
// stored. Any SQLite error, corrupt frame, checksum mismatch, or session-identity conflict (e.g. --sessions N needing
// distinct Studio sessions) is treated as a cache miss rather than returning stale or damaged data.
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { createHash } from "node:crypto";
import { createRequire } from "node:module";
import { fileURLToPath } from "node:url";
import { constants, zstdCompressSync, zstdDecompressSync } from "node:zlib";
import { HARNESS_FILES } from "./harness.mjs";

const require = createRequire(import.meta.url);
const SCHEMA = 1;
const KEY_VERSION = 1;
const DEFAULT_CAP = 2_000_000_000;
const TOUCH_AFTER_MS = 6 * 3600_000;
const SHA256_RE = /^[0-9a-f]{64}$/;
const VALID_KINDS = new Set(["physics-raw", "solver-trace", "parity-sim", "cost-parity"]);

export function captureCacheOff(env = process.env) {
	if (env.AV_CAPTURE_CACHE === "0") return "AV_CAPTURE_CACHE=0";
	if (typeof zstdCompressSync !== "function" || typeof zstdDecompressSync !== "function") return "no zstd in this Node";
	try {
		const mod = require("node:sqlite");
		if (typeof mod?.DatabaseSync !== "function") return "no node:sqlite in this Node";
	} catch {
		return "no node:sqlite in this Node";
	}
	return null;
}

export function captureCacheDirectory(env = process.env) {
	if (env.AV_CAPTURE_CACHE_DIR) return env.AV_CAPTURE_CACHE_DIR;
	return path.join(os.homedir(), ".cache", "r-engine-sim-captures");
}

// Deterministic JSON encoding with recursively sorted object keys.
export function canonicalJson(value) {
	if (value === null || typeof value !== "object") return JSON.stringify(value);
	if (Array.isArray(value)) return "[" + value.map(canonicalJson).join(",") + "]";
	const keys = Object.keys(value).filter(k => value[k] !== undefined).sort();
	return "{" + keys.map(k => JSON.stringify(k) + ":" + canonicalJson(value[k])).join(",") + "}";
}

function sha256Hex(data) {
	return createHash("sha256").update(data).digest("hex");
}

// Canonical sorted list of FFlag / FastLog override strings.
export function normalizeFlagOverrides(overrides) {
	if (overrides == null || overrides === "") return [];
	if (Array.isArray(overrides)) {
		return overrides.map(s => String(s).trim()).filter(Boolean).sort();
	}
	if (typeof overrides === "string") {
		return overrides.split(/[;\r\n,]+/).map(s => s.trim()).filter(Boolean).sort();
	}
	if (typeof overrides === "object") {
		return Object.entries(overrides)
			.filter(([, v]) => v !== undefined && v !== null)
			.map(([k, v]) => `${k}=${v}`)
			.sort();
	}
	return null;
}

// Stat-keyed SHA-256 for large executables (Studio, simulator binary, bootstrap DLL) so repeat lookups avoid re-reading
// hundreds of megabytes from disk while still invalidating immediately whenever a binary's size or mtime changes.
export function fileDigestCached(filePath, cacheFile = path.join(os.tmpdir(), "r-engine-capture-bin-cache.json")) {
	if (!filePath || typeof filePath !== "string") return null;
	let resolved, st;
	try {
		resolved = fs.realpathSync(filePath);
		st = fs.statSync(resolved);
		if (!st.isFile()) return null;
	} catch {
		return null;
	}
	const entryKey = `${resolved}|${st.size}|${Math.trunc(st.mtimeMs)}`;
	let cache = {};
	try { cache = JSON.parse(fs.readFileSync(cacheFile, "utf8")) || {}; } catch {}
	if (typeof cache[entryKey] === "string" && SHA256_RE.test(cache[entryKey])) return cache[entryKey];
	let digest;
	try {
		const hash = createHash("sha256");
		const fd = fs.openSync(resolved, "r");
		const buf = Buffer.allocUnsafe(1 << 20);
		try {
			for (;;) {
				const n = fs.readSync(fd, buf, 0, buf.length, null);
				if (n <= 0) break;
				hash.update(buf.subarray(0, n));
			}
		} finally {
			fs.closeSync(fd);
		}
		digest = hash.digest("hex");
	} catch {
		return null;
	}
	try {
		const next = Object.fromEntries(Object.entries(cache).slice(-63));
		next[entryKey] = digest;
		const tmp = `${cacheFile}.${process.pid}.${Math.random().toString(36).slice(2, 8)}.tmp`;
		fs.writeFileSync(tmp, JSON.stringify(next));
		try { fs.renameSync(tmp, cacheFile); } catch { try { fs.rmSync(tmp, { force: true }); } catch {} }
	} catch {}
	return digest;
}

// Combined digest of the simulator CLI binary and its sibling bootstrap DLL (if present next to it).
export function simBinaryDigest(simExe, cacheFile) {
	const cliHash = fileDigestCached(simExe, cacheFile);
	if (!cliHash) return null;
	const parts = [["cli", cliHash]];
	const dir = path.dirname(path.resolve(simExe));
	for (const sibling of HARNESS_FILES) {
		const candidate = path.join(dir, sibling);
		if (fs.existsSync(candidate)) {
			const h = fileDigestCached(candidate, cacheFile);
			if (!h) return null;
			parts.push([sibling, h]);
		}
	}
	return sha256Hex(canonicalJson(parts));
}

// Strictly validates every required capture cache key field and returns { key, canonical } or null (refuse to cache).
export function captureKey(input) {
	if (!input || typeof input !== "object") return null;
	const {
		kind,
		sceneSourceSha256,
		studioBuild,
		studioExeSha256,
		simExeSha256,
		solverKey,
		solverStartup,
		residue,
		flagFileSha256,
		flagOverrides,
		preludeHash,
		clients,
		mode,
		identity,
		takes = 1,
		birthWitness = false,
		extra = null,
		requireFlagFile = false,
		requireResidue = false,
	} = input;

	if (!VALID_KINDS.has(kind)) return null;
	if (typeof sceneSourceSha256 !== "string" || !SHA256_RE.test(sceneSourceSha256)) return null;
	if (typeof studioBuild !== "string" || !studioBuild.trim()) return null;
	if (typeof studioExeSha256 !== "string" || !SHA256_RE.test(studioExeSha256)) return null;
	if (typeof simExeSha256 !== "string" || !SHA256_RE.test(simExeSha256)) return null;
	if (typeof solverKey !== "string" || !solverKey.trim()) return null;
	if (solverStartup === undefined || (solverStartup !== null && typeof solverStartup !== "object")) return null;
	if (residue === undefined) return null;
	if (requireResidue && !(Number.isInteger(residue) && residue >= 0 && residue <= 3)) return null;
	if (residue !== null && !(Number.isInteger(residue) && residue >= 0 && residue <= 3)) return null;
	if (flagFileSha256 === undefined) return null;
	if (requireFlagFile && (typeof flagFileSha256 !== "string" || !SHA256_RE.test(flagFileSha256))) return null;
	if (flagFileSha256 !== null && (typeof flagFileSha256 !== "string" || !SHA256_RE.test(flagFileSha256))) return null;
	const normalizedOverrides = normalizeFlagOverrides(flagOverrides);
	if (!Array.isArray(normalizedOverrides)) return null;
	if (typeof preludeHash !== "string" || !SHA256_RE.test(preludeHash)) return null;
	if (!Number.isInteger(clients) || clients < 0) return null;
	if (typeof mode !== "string" || !mode.trim()) return null;
	if (identity === undefined || (identity !== null && !Number.isInteger(identity))) return null;
	if (!Number.isInteger(takes) || takes < 1) return null;
	if (typeof birthWitness !== "boolean" && typeof birthWitness !== "string") return null;
	if (extra !== null && typeof extra !== "object") return null;

	const record = {
		version: KEY_VERSION,
		kind,
		sceneSourceSha256,
		studioBuild: studioBuild.trim(),
		studioExeSha256,
		simExeSha256,
		solverKey: solverKey.trim(),
		solverStartup,
		residue,
		flagFileSha256,
		flagOverrides: normalizedOverrides,
		preludeHash,
		clients,
		mode: mode.trim(),
		identity,
		takes,
		birthWitness,
		...(extra ? { extra } : {}),
	};
	const canonical = canonicalJson(record);
	return { key: sha256Hex(canonical), canonical, record };
}

const compress = buf => zstdCompressSync(buf, {
	params: {
		[constants.ZSTD_c_compressionLevel]: 3,
		[constants.ZSTD_c_checksumFlag]: 1,
	},
});

function packEntry(meta, payload) {
	const metaBuf = Buffer.from(JSON.stringify(meta), "utf8");
	const payloadBuf = Buffer.isBuffer(payload) ? payload : Buffer.from(payload);
	const header = Buffer.allocUnsafe(4);
	header.writeUInt32LE(metaBuf.length, 0);
	return compress(Buffer.concat([header, metaBuf, payloadBuf]));
}

function unpackEntry(compressed) {
	const raw = zstdDecompressSync(compressed);
	if (raw.length < 4) return null;
	const metaLen = raw.readUInt32LE(0);
	if (4 + metaLen > raw.length) return null;
	const meta = JSON.parse(raw.subarray(4, 4 + metaLen).toString("utf8"));
	if (!meta || typeof meta !== "object") return null;
	const payload = Buffer.from(raw.subarray(4 + metaLen));
	return { meta, payload };
}

export function openCaptureCache(dir = captureCacheDirectory(), cap = Number(process.env.AV_CAPTURE_CACHE_MAX_BYTES) || DEFAULT_CAP) {
	const { DatabaseSync } = require("node:sqlite");
	fs.mkdirSync(dir, { recursive: true });
	const dbPath = path.join(dir, "captures.sqlite");
	const db = new DatabaseSync(dbPath);
	try {
		db.exec("PRAGMA busy_timeout = 60000");
		db.exec("PRAGMA auto_vacuum = INCREMENTAL");
		try { db.exec("PRAGMA journal_mode = DELETE"); } catch {}
		db.exec("PRAGMA synchronous = NORMAL");
		db.exec("CREATE TABLE IF NOT EXISTS meta (name TEXT PRIMARY KEY, value TEXT NOT NULL)");
		db.exec("CREATE TABLE IF NOT EXISTS entries (key TEXT PRIMARY KEY, kind TEXT NOT NULL, session_id TEXT, data BLOB NOT NULL, size INTEGER NOT NULL, used INTEGER NOT NULL)");
		db.exec("CREATE INDEX IF NOT EXISTS entries_used ON entries (used)");
		const schema = db.prepare("SELECT value FROM meta WHERE name = 'schema'").get()?.value;
		if (schema == null) db.prepare("INSERT OR IGNORE INTO meta (name, value) VALUES ('schema', ?)").run(String(SCHEMA));
		else if (Number(schema) !== SCHEMA) throw new Error(`capture cache schema ${schema}, expected ${SCHEMA}`);
	} catch (error) {
		try { db.close(); } catch {}
		throw error;
	}

	const selectStmt = db.prepare("SELECT kind, session_id, data, used FROM entries WHERE key = ?");
	const insertStmt = db.prepare("INSERT OR REPLACE INTO entries (key, kind, session_id, data, size, used) VALUES (?, ?, ?, ?, ?, ?)");
	const touchStmt = db.prepare("UPDATE entries SET used = ? WHERE key = ?");
	const totalStmt = db.prepare("SELECT COALESCE(SUM(size), 0) AS bytes FROM entries");
	const oldestStmt = db.prepare("SELECT key, size FROM entries ORDER BY used LIMIT 256");
	const removeStmt = db.prepare("DELETE FROM entries WHERE key = ?");

	let disabled = false, lastUsed = 0;
	const stamp = () => {
		const now = Date.now();
		lastUsed = now > lastUsed ? now : lastUsed + 1;
		return lastUsed;
	};
	const disable = () => {
		disabled = true;
		try { db.close(); } catch {}
	};

	return {
		dir,
		dbPath,
		get(key, { excludeSessionIds = null } = {}) {
			if (disabled || !key || typeof key !== "string" || !SHA256_RE.test(key)) return null;
			try {
				const row = selectStmt.get(key);
				if (!row) return null;
				if (excludeSessionIds && row.session_id && excludeSessionIds.has(row.session_id)) return null;
				const unpacked = unpackEntry(row.data);
				if (!unpacked) return null;
				if (excludeSessionIds && unpacked.meta?.sessionId && excludeSessionIds.has(unpacked.meta.sessionId)) return null;
				const now = Date.now();
				if (now - Number(row.used) > TOUCH_AFTER_MS) {
					try { touchStmt.run(stamp(), key); } catch {}
				}
				return unpacked;
			} catch (error) {
				if (/SQLITE_(CORRUPT|NOTADB|IOERR)/.test(error.code ?? error.message)) disable();
				return null;
			}
		},
		put(key, kind, meta, payload) {
			if (disabled || !key || typeof key !== "string" || !SHA256_RE.test(key) || !VALID_KINDS.has(kind)) return false;
			if (!meta || typeof meta !== "object") return false;
			try {
				const data = packEntry(meta, payload);
				const now = stamp();
				const sessionId = typeof meta.sessionId === "string" ? meta.sessionId : null;
				db.exec("BEGIN IMMEDIATE");
				try {
					insertStmt.run(key, kind, sessionId, data, data.length, now);
					let bytes = Number(totalStmt.get().bytes);
					let removed = 0;
					while (bytes > cap) {
						const victims = oldestStmt.all();
						if (!victims.length) break;
						for (const v of victims) {
							if (v.key === key && victims.length === 1) break;
							if (v.key === key) continue;
							removeStmt.run(v.key);
							removed++;
							bytes -= Number(v.size);
							if (bytes <= cap * 0.9) break;
						}
						if (victims.length === 1 && victims[0].key === key) break;
					}
					db.exec("COMMIT");
					if (removed) try { db.exec("PRAGMA incremental_vacuum(4096)"); } catch {}
				} catch (error) {
					try { db.exec("ROLLBACK"); } catch {}
					throw error;
				}
				return true;
			} catch (error) {
				if (/SQLITE_(CORRUPT|NOTADB|IOERR)/.test(error.code ?? error.message)) disable();
				return false;
			}
		},
		stats() {
			if (disabled) return { entries: 0, bytes: 0, disabled: true };
			try {
				const row = db.prepare("SELECT COUNT(*) AS n, COALESCE(SUM(size), 0) AS bytes FROM entries").get();
				return { entries: Number(row.n), bytes: Number(row.bytes), disabled: false };
			} catch {
				return { entries: 0, bytes: 0, disabled: true };
			}
		},
		close() {
			if (disabled) return;
			disabled = true;
			try { db.close(); } catch {}
		},
	};
}

// Reads existing nativeSession IDs already stored for a scene in the raw truth cache so --sessions N never reuses
// the same Studio session twice.
export function existingTruthSessionIds(truthCacheDir, studio, sceneHash, preludeHash) {
	const ids = new Set();
	if (!truthCacheDir || !studio || !sceneHash || !preludeHash) return ids;
	const parent = path.join(truthCacheDir, studio, sceneHash, preludeHash);
	if (!fs.existsSync(parent)) return ids;
	try {
		for (const dir of fs.readdirSync(parent, { withFileTypes: true })) {
			if (!dir.isDirectory()) continue;
			if (dir.name === "pending") {
				const pendingRoot = path.join(parent, "pending");
				for (const modeDir of fs.readdirSync(pendingRoot, { withFileTypes: true })) {
					if (!modeDir.isDirectory()) continue;
					const folder = path.join(pendingRoot, modeDir.name);
					for (const file of fs.readdirSync(folder)) {
						if (!/^[0-9a-f]{64}\.json$/.test(file)) continue;
						try {
							const raw = JSON.parse(fs.readFileSync(path.join(folder, file), "utf8"));
							if (typeof raw?.nativeSession === "string") ids.add(raw.nativeSession);
						} catch {}
					}
				}
				continue;
			}
			const first = path.join(parent, dir.name, "0.json");
			if (!fs.existsSync(first)) continue;
			try {
				const raw = JSON.parse(fs.readFileSync(first, "utf8"));
				if (typeof raw?.nativeSession === "string") ids.add(raw.nativeSession);
			} catch {}
		}
	} catch {}
	return ids;
}

// CLI bridge for non-Node callers (tools/parity/capture_sim.py) so every tool shares one canonical key builder and
// one zstd+SQLite LRU store. Reads a JSON request from stdin and writes JSON to stdout.
function runCli(argv) {
	const mode = argv[0];
	if (mode !== "get-batch" && mode !== "put-batch") {
		console.error("usage: node tools/physics/capture-cache.mjs get-batch|put-batch");
		process.exitCode = 2;
		return;
	}
	if (captureCacheOff()) {
		process.stdout.write(JSON.stringify({ off: true, results: [] }) + "\n");
		return;
	}
	const req = JSON.parse(fs.readFileSync(0, "utf8"));
	const cache = openCaptureCache(req.dir || captureCacheDirectory());
	try {
		if (mode === "get-batch") {
			const results = (req.items || []).map(item => {
				const studioExeSha256 = item.studioExeSha256 ?? (item.studioExe ? fileDigestCached(item.studioExe) : null);
				const simExeSha256 = item.simExeSha256 ?? (item.simExe ? simBinaryDigest(item.simExe) : null);
				const built = captureKey({ ...item, studioExeSha256, simExeSha256 });
				if (!built) return { hit: false, key: null };
				const found = cache.get(built.key);
				if (!found) return { hit: false, key: built.key };
				return { hit: true, key: built.key, meta: found.meta, payload: found.payload.toString("utf8") };
			});
			process.stdout.write(JSON.stringify({ off: false, results }) + "\n");
		} else {
			const results = (req.items || []).map(item => {
				const studioExeSha256 = item.studioExeSha256 ?? (item.studioExe ? fileDigestCached(item.studioExe) : null);
				const simExeSha256 = item.simExeSha256 ?? (item.simExe ? simBinaryDigest(item.simExe) : null);
				const built = captureKey({ ...item, studioExeSha256, simExeSha256 });
				if (!built) return { stored: false, key: null };
				const stored = cache.put(built.key, item.kind, item.meta || {}, Buffer.from(String(item.payload ?? ""), "utf8"));
				return { stored, key: built.key };
			});
			process.stdout.write(JSON.stringify({ off: false, results }) + "\n");
		}
	} finally {
		cache.close();
	}
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
	runCli(process.argv.slice(2));
}
