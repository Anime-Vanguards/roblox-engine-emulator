// Step clocks that truth decoding derives from raw capture witnesses, kept between boards (score-pack.mjs).
// A fixture that stored a clock with unresolved frames sends decode() to the raw capture cache for the original
// witness: it reads every numbered take of every complete session of the scene (multi-megabyte JSON each) and measures
// the clock again. That was about nine tenths of a board's truth decoding. The result depends only on the fixture,
// whether its archived object is present, the complete raw sessions on disk (a complete session never changes), the
// Studio pin, the prelude and the decoding code, so one value per scene is kept under a key of exactly those.
// Values go through v8 serialization, which keeps -0, NaN, undefined, Maps and typed arrays as they were.
// Kill switch: AV_TRUTH_SLAB_CACHE=0 (AV_BOARD_FAST=0 turns it off with the other board speedups).
import fs from "node:fs";
import path from "node:path";
import v8 from "node:v8";
import { digest, here, preludeHash, studio } from "./scenario.mjs";
import { scorePack } from "./score-pack.mjs";

const VERSION = 1;

export function slabOff(env = process.env) {
	if (env.AV_BOARD_FAST === "0") return "AV_BOARD_FAST=0";
	if (env.AV_TRUTH_SLAB_CACHE === "0") return "AV_TRUTH_SLAB_CACHE=0";
	return null;
}

// The digest of a module and every relative module it imports, so a change anywhere in the decoding code is a new key.
const closures = new Map();
export function moduleClosureDigest(entry, root = here) {
	const start = path.resolve(root, entry);
	if (closures.has(start)) return closures.get(start);
	const seen = new Map(), stack = [start];
	while (stack.length) {
		const file = stack.pop();
		if (seen.has(file)) continue;
		const text = fs.readFileSync(file, "utf8");
		seen.set(file, digest(text));
		for (const [, spec] of text.matchAll(/(?:^|[\s;])(?:import|export)\s[^'"]*?from\s*["'](\.{1,2}\/[^"']+)["']/g)) stack.push(path.resolve(path.dirname(file), spec));
		for (const [, spec] of text.matchAll(/import\(\s*["'](\.{1,2}\/[^"']+)["']\s*\)/g)) stack.push(path.resolve(path.dirname(file), spec));
	}
	const value = digest(JSON.stringify([...seen].map(([f, d]) => [path.relative(root, f).replace(/\\/g, "/"), d]).sort()));
	closures.set(start, value);
	return value;
}

// Complete raw capture sessions of a scene (their names; a complete session's files never change).
export function rawSessions(s, rawCache) {
	if (!rawCache) return [];
	const parent = path.join(rawCache, studio, s.hash, preludeHash);
	try {
		return fs.readdirSync(parent, { withFileTypes: true })
			.filter(e => e.isDirectory() && fs.existsSync(path.join(parent, e.name, "complete.json"))).map(e => e.name).sort();
	} catch { return []; }
}

// A memo for one scene's decode: decode() asks it before measuring a clock from a raw witness and tells it each clock it
// measured that way. null when the store is off or the scene's fixture could not be read.
export function clockMemo(s, ref, rawCache) {
	if (slabOff() || !ref || ref.missing || ref.readErr || ref.archivedErr || !ref.hash) return null;
	const pack = scorePack();
	if (!pack) return null;
	const key = "clock:" + digest(JSON.stringify([VERSION, moduleClosureDigest("truth.mjs"), studio, preludeHash, s.name, s.hash, s.frames,
		ref.hash, ref.archivedFile ? ref.archivedBuf != null : null, rawCache ?? null, rawSessions(s, rawCache)]));
	let stored = null;
	try {
		const raw = pack.get(key);
		if (raw) stored = v8.deserialize(raw);
		if (stored && !(stored instanceof Map)) stored = null;
	} catch { stored = null; }
	const added = new Map();
	return {
		key,
		// undefined: not measured before
		get(side, index) {
			const raw = stored?.get(side + "/" + index);
			return raw === undefined ? undefined : v8.deserialize(raw);
		},
		// The value is serialized now, so a later change to the returned object cannot reach the store.
		set(side, index, value) { added.set(side + "/" + index, v8.serialize(value)); },
		save() {
			if (!added.size) return;
			const all = new Map(stored ?? []);
			for (const [k, v] of added) all.set(k, v);
			pack.put("clock", key, v8.serialize(all));
			added.clear();
		},
	};
}
