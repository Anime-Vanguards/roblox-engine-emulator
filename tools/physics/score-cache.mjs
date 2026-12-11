// A per-scene cache of scored rows, so scoring an unchanged r-engine executable again skips the scenes it already scored.
// A row is reused only when everything that could change it is the same: the executable's SHA-256, every R_ENGINE_*
// variable, the scene's source, its truth file (and whether its archived object and raw step witnesses are present),
// the solver profile (startup setting, residue and flag file), the Studio pin, the score version, the requested birth
// ticks, and the scorer itself (every tools/physics module and Luau helper, and the batch runner it falls back to).
// A scene edit changes only that scene's key. A row whose scoring failed (r-engine error, timeout, missing archive) is never
// stored.
//
// Never used under --ci, --capture, --perf or the merge train's gates (GATE_* or AV_MERGE_TRAIN* set): those must
// score from scratch. Kill switch: AV_SCORE_CACHE=0. Directory: AV_SCORE_CACHE_DIR.
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { here, digest, preludeHash, studio, solver } from "./scenario.mjs";
import { atomic, cacheDirectory } from "./truth.mjs";

const VERSION = 1;

export function scoreCacheDirectory() {
	if (process.env.AV_SCORE_CACHE_DIR) return process.env.AV_SCORE_CACHE_DIR;
	return path.join(os.homedir(), ".cache", "r-engine-physics-scores");
}

// Why the cache is off for this run, or null when it may be used.
export function scoreCacheOff(opts, env = process.env) {
	if (env.AV_SCORE_CACHE === "0") return "AV_SCORE_CACHE=0";
	if (opts.ci) return "--ci";
	if (opts.capture) return "--capture";
	if (opts.perf) return "--perf";
	if (Object.keys(env).some(k => /^GATE_|^AV_MERGE_?TRAIN/i.test(k))) return "merge-train gate";
	return null;
}

// The scorer's own files: a change to any of them rescoring everything is the point.
export function scorerDigest(root = here) {
	const files = fs.readdirSync(root).filter(f => /\.(mjs|luau)$/.test(f)).sort().map(f => path.join(root, f));
	files.push(path.join(root, "../parity/run.mjs"), path.join(root, "remote-band.json"));
	return digest(JSON.stringify(files.map(f => [path.relative(root, f).replace(/\\/g, "/"), fs.existsSync(f) ? digest(fs.readFileSync(f)) : null])));
}

export function rEngineEnvironment(env = process.env) {
	return Object.keys(env).filter(k => /^R_ENGINE_/i.test(k)).sort().map(k => [k.toUpperCase(), env[k]]);
}

// Completed raw capture sessions for a scene: decode() may read a step witness from them, so their presence is part of
// the key (their content is pinned by the fixture's rawSha256).
let rawScenes;
function rawSessions(s) {
	const rawCache = cacheDirectory();
	if (!rawCache) return [];
	// (the raw cache's scene folders are listed once per run; a scene without one has no sessions. AV_BOARD_FAST=0: each
	// scene's folder is read, as before)
	if (process.env.AV_BOARD_FAST !== "0") {
		if (rawScenes === undefined) {
			try { rawScenes = { dir: rawCache, names: new Set(fs.readdirSync(path.join(rawCache, studio))) }; }
			catch (error) { rawScenes = error.code === "ENOENT" ? { dir: rawCache, names: new Set() } : null; }
		}
		if (rawScenes?.dir === rawCache && !rawScenes.names.has(s.hash)) return [];
	}
	const parent = path.join(rawCache, studio, s.hash, preludeHash);
	try {
		return fs.readdirSync(parent, { withFileTypes: true })
			.filter(e => e.isDirectory() && fs.existsSync(path.join(parent, e.name, "complete.json"))).map(e => e.name).sort();
	} catch { return []; }
}

// null: this scene's row is not cached (its truth could not be read).
export function sceneKey(s, run, ref) {
	const truth = !ref ? null : ref.missing ? "missing" : ref.readErr || ref.archivedErr ? null : [ref.hash, ref.archivedFile ? ref.archivedBuf != null : null];
	if (truth === null) return null;
	return digest(JSON.stringify([VERSION, run, s.name, s.context, s.frames, s.hash, digest(s.text ?? ""), preludeHash, truth, rawSessions(s)]));
}

// What every scene in this run shares.
export function runKey({ build, scoreVersion, birthTicks, scorer }) {
	return [build, scoreVersion, scorer, rEngineEnvironment(), solver.name, solver.key ?? solver.name, solver.startup ?? null, solver.flagFile ?? null,
		studio, birthTicks ?? null];
}

const file = (dir, key) => path.join(dir, key.slice(0, 2), key + ".json");

export function readCachedRow(dir, key) {
	if (!key) return null;
	try {
		const stored = JSON.parse(fs.readFileSync(file(dir, key), "utf8"));
		return stored?.key === key && stored.row && typeof stored.row === "object" ? stored.row : null;
	} catch { return null; }
}

export function writeCachedRow(dir, key, row) {
	if (!key) return;
	try {
		fs.mkdirSync(path.dirname(file(dir, key)), { recursive: true });
		atomic(file(dir, key), JSON.stringify({ key, row }));
	} catch {}
}

// AV_SCORE_CACHE_MIGRATE=1: removes the per-row files of this cache once the board store (score-pack.mjs) holds rows.
// None of them can be read again: each key holds the scorer's digest, and the board store came with a new scorer. Only
// files named like this cache's (<2 hex>/<64 hex>.json) and the folders they leave empty are removed.
export function migrateScoreCache(dir = scoreCacheDirectory()) {
	let files = 0, bytes = 0;
	let shards;
	try { shards = fs.readdirSync(dir, { withFileTypes: true }); } catch { return { files, bytes }; }
	for (const shard of shards) {
		if (!shard.isDirectory() || !/^[0-9a-f]{2}$/.test(shard.name)) continue;
		const folder = path.join(dir, shard.name);
		for (const name of fs.readdirSync(folder)) {
			if (!/^[0-9a-f]{64}\.json$/.test(name)) continue;
			const file = path.join(folder, name);
			try { bytes += fs.statSync(file).size; fs.unlinkSync(file); files++; } catch {}
		}
		try { fs.rmdirSync(folder); } catch {}
	}
	return { files, bytes };
}
