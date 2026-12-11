import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { createHash, randomBytes } from "node:crypto";
import { createRequire } from "node:module";
import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";
import {
	canonicalJson,
	captureCacheOff,
	captureKey,
	existingTruthSessionIds,
	fileDigestCached,
	normalizeFlagOverrides,
	openCaptureCache,
	simBinaryDigest,
} from "./capture-cache.mjs";
import { quarterStepResidue, requestedSiblingResidues } from "./capture.mjs";
import { HARNESS_FILES } from "./harness.mjs";

const require = createRequire(import.meta.url);
const here = path.dirname(fileURLToPath(import.meta.url));
const sha = s => createHash("sha256").update(s).digest("hex");

function baseInput() {
	return {
		kind: "physics-raw",
		sceneSourceSha256: sha("scene-v1"),
		studioBuild: "0.749.0.7491426",
		studioExeSha256: sha("studio-exe-v1"),
		simExeSha256: sha("sim-exe-v1"),
		solverKey: "nextgen",
		solverStartup: { setting: "Enabled", fluid: null, radius: null },
		residue: 2,
		flagFileSha256: sha("flags-v1"),
		flagOverrides: ["DFFlagB=True", "DFFlagA=False"],
		preludeHash: sha("prelude-and-capture-luau-v1"),
		clients: 0,
		mode: "trace",
		identity: 2,
		takes: 2,
		birthWitness: true,
		extra: { b: 2, a: 1 },
		requireFlagFile: true,
		requireResidue: true,
	};
}

test("captureKey mutates on every single canonical input and matches identically on canonical reorderings", () => {
	const dir = fs.mkdtempSync(path.join(os.tmpdir(), "cap-cache-key-"));
	try {
		const cache = openCaptureCache(dir, 50_000_000);
		const base = baseInput();
		const built = captureKey(base);
		assert.ok(built && /^[0-9a-f]{64}$/.test(built.key));
		const payload = Buffer.from("exact-raw-take-bytes\n\x00\xff", "binary");
		assert.equal(cache.put(built.key, base.kind, { sessionId: "sess-1", takes: 2 }, payload), true);

		// Reordered object keys and flagOverrides hit the exact same key and return byte-identical payload.
		const reordered = {
			...base,
			solverStartup: { radius: null, fluid: null, setting: "Enabled" },
			flagOverrides: "DFFlagA=False;DFFlagB=True",
			extra: { a: 1, b: 2 },
		};
		const hitKey = captureKey(reordered);
		assert.equal(hitKey.key, built.key);
		const hit = cache.get(hitKey.key);
		assert.ok(hit);
		assert.equal(hit.meta.sessionId, "sess-1");
		assert.deepEqual(hit.payload, payload);

		// Mutate EVERY key input individually and assert 100% miss.
		const mutations = [
			["kind", { kind: "solver-trace" }],
			["sceneSourceSha256", { sceneSourceSha256: sha("scene-v2") }],
			["studioBuild", { studioBuild: "0.749.0.7491427" }],
			["studioExeSha256", { studioExeSha256: sha("studio-exe-v2") }],
			["simExeSha256", { simExeSha256: sha("sim-exe-v2") }],
			["solverKey", { solverKey: "legacy" }],
			["solverStartup", { solverStartup: { setting: "Enabled", fluid: "Experimental", radius: null } }],
			["residue", { residue: 3 }],
			["flagFileSha256", { flagFileSha256: sha("flags-v2") }],
			["flagOverrides", { flagOverrides: ["DFFlagA=True", "DFFlagB=True"] }],
			["preludeHash", { preludeHash: sha("prelude-and-capture-luau-v2") }],
			["clients", { clients: 1 }],
			["mode", { mode: "solver-trace" }],
			["identity", { identity: 4 }],
			["takes", { takes: 3 }],
			["birthWitness", { birthWitness: "independent" }],
			["extra", { extra: { a: 1, b: 3 } }],
		];
		for (const [label, patch] of mutations) {
			const mutated = captureKey({ ...base, ...patch });
			assert.ok(mutated, `mutation ${label} must still produce a valid key`);
			assert.notEqual(mutated.key, built.key, `mutation ${label} must change key`);
			assert.equal(cache.get(mutated.key), null, `mutation ${label} must miss cache`);
		}
		cache.close();
	} finally {
		fs.rmSync(dir, { recursive: true, force: true });
	}
});

test("captureKey fails closed (returns null) when any required field is missing or invalid", () => {
	const base = baseInput();
	const invalidCases = [
		{ kind: "unknown" },
		{ sceneSourceSha256: "" },
		{ sceneSourceSha256: "not-a-sha" },
		{ studioBuild: "" },
		{ studioExeSha256: null },
		{ simExeSha256: undefined },
		{ solverKey: "" },
		{ solverStartup: undefined },
		{ residue: undefined },
		{ residue: 4 },
		{ residue: -1 },
		{ residue: null, requireResidue: true },
		{ flagFileSha256: undefined },
		{ flagFileSha256: null, requireFlagFile: true },
		{ flagFileSha256: "short" },
		{ preludeHash: null },
		{ clients: -1 },
		{ mode: "" },
		{ identity: undefined },
		{ takes: 0 },
	];
	for (const patch of invalidCases) {
		assert.equal(captureKey({ ...base, ...patch }), null, `expected null for ${JSON.stringify(patch)}`);
	}
	// Null residue / flagFile / solverStartup / identity are permitted only when not required.
	const nonResidue = captureKey({
		...base,
		residue: null,
		requireResidue: false,
		flagFileSha256: null,
		requireFlagFile: false,
		solverStartup: null,
		identity: null,
	});
	assert.ok(nonResidue && /^[0-9a-f]{64}$/.test(nonResidue.key));
	assert.deepEqual(normalizeFlagOverrides("B=2; A=1\nC=3"), ["A=1", "B=2", "C=3"]);
	assert.equal(canonicalJson({ b: 1, a: { y: 2, x: 3 } }), '{"a":{"x":3,"y":2},"b":1}');
});

test("capture cache fails closed on corrupt frames and corrupt databases, enforces LRU cap, and excludes existing truth sessions", () => {
	const dir = fs.mkdtempSync(path.join(os.tmpdir(), "cap-cache-fail-"));
	let cache = null, cache2 = null;
	try {
		cache = openCaptureCache(dir, 1024);
		const k1 = sha("k1"), k2 = sha("k2"), k3 = sha("k3");
		// Put an entry, close, corrupt its zstd blob directly in SQLite, reopen: get() must return null, never throw.
		assert.equal(cache.put(k1, "physics-raw", { sessionId: "s1" }, Buffer.from("hello world")), true);
		cache.close();
		cache = null;
		const { DatabaseSync } = require("node:sqlite");
		const rawDb = new DatabaseSync(path.join(dir, "captures.sqlite"));
		try {
			rawDb.prepare("UPDATE entries SET data = ? WHERE key = ?").run(Buffer.from([0x28, 0xb5, 0x2f, 0xfd, 0x00, 0x99, 0xaa]), k1);
		} finally {
			rawDb.close();
		}
		cache2 = openCaptureCache(dir, 1024);
		assert.equal(cache2.get(k1), null, "corrupt zstd frame must miss cleanly");

		// LRU eviction under small cap (random incompressible payloads > 512 B each).
		const bigA = randomBytes(700);
		const bigB = randomBytes(700);
		assert.equal(cache2.put(k2, "physics-raw", { sessionId: "s2" }, bigA), true);
		assert.equal(cache2.put(k3, "physics-raw", { sessionId: "s3" }, bigB), true);
		assert.equal(cache2.get(k2), null, "oldest entry evicted when over LRU cap");
		assert.deepEqual(cache2.get(k3).payload, bigB, "newest entry retained");

		// Session exclusion for --sessions N.
		const truthCache = path.join(dir, "truth");
		const sceneHash = sha("scene-s"), preHash = sha("pre-s");
		const existingDir = path.join(truthCache, "0.749", sceneHash, preHash, "run-1");
		fs.mkdirSync(existingDir, { recursive: true });
		fs.writeFileSync(path.join(existingDir, "0.json"), JSON.stringify({ nativeSession: "s3" }));
		const exclude = existingTruthSessionIds(truthCache, "0.749", sceneHash, preHash);
		assert.ok(exclude.has("s3"));
		assert.equal(cache2.get(k3, { excludeSessionIds: exclude }), null, "must refuse session already in truth cache");
		assert.ok(cache2.get(k3, { excludeSessionIds: new Set(["other"]) }), "different session id hits");
		cache2.close();
		cache2 = null;

		// Completely corrupt SQLite file: openCaptureCache throws cleanly or callers fail closed.
		const badDir = path.join(dir, "bad");
		fs.mkdirSync(badDir, { recursive: true });
		fs.writeFileSync(path.join(badDir, "captures.sqlite"), "not a sqlite file at all");
		assert.throws(() => openCaptureCache(badDir));
	} finally {
		cache?.close();
		cache2?.close();
		fs.rmSync(dir, { recursive: true, force: true });
	}
});

test("captureCacheOff respects AV_CAPTURE_CACHE=0 and binary/CLI helpers round-trip byte-identically", () => {
	assert.equal(captureCacheOff({ AV_CAPTURE_CACHE: "0" }), "AV_CAPTURE_CACHE=0");
	assert.equal(captureCacheOff({}), null);

	const dir = fs.mkdtempSync(path.join(os.tmpdir(), "cap-cache-cli-"));
	try {
		const binDir = path.join(dir, "bin");
		fs.mkdirSync(binDir, { recursive: true });
		const studioExe = path.join(binDir, "Studio.exe");
		const simExe = path.join(binDir, "sim-cli.exe");
		const bootDll = path.join(binDir, HARNESS_FILES[0]);
		const binCache = path.join(dir, "bin-cache.json");
		fs.writeFileSync(studioExe, "studio-v1");
		fs.writeFileSync(simExe, "sim-v1");
		fs.writeFileSync(bootDll, "boot-v1");

		const d1 = fileDigestCached(studioExe, binCache);
		assert.equal(d1, sha("studio-v1"));
		const s1 = simBinaryDigest(simExe, binCache);
		assert.ok(s1);
		// Mutating sibling bootstrap DLL must invalidate simBinaryDigest.
		fs.writeFileSync(bootDll, "boot-v2-changed");
		const s2 = simBinaryDigest(simExe, binCache);
		assert.notEqual(s2, s1);

		const cli = path.join(here, "capture-cache.mjs");
		const cacheDir = path.join(dir, "store");
		const item = {
			kind: "parity-sim",
			sceneSourceSha256: sha("probe-1"),
			studioBuild: "0.749.0.7491426",
			studioExe,
			simExe,
			solverKey: "parity",
			solverStartup: null,
			residue: null,
			flagFileSha256: null,
			flagOverrides: [],
			preludeHash: sha("parity-wrap-v1"),
			clients: 1,
			mode: "parity-client",
			identity: 2,
			takes: 1,
			birthWitness: false,
		};
		const putRes = spawnSync(process.execPath, [cli, "put-batch"], {
			input: JSON.stringify({ dir: cacheDir, items: [{ ...item, meta: { ok: true }, payload: '{"lines":["a","b"]}' }] }),
			encoding: "utf8",
			windowsHide: true,
		});
		assert.equal(putRes.status, 0, putRes.stderr);
		assert.equal(JSON.parse(putRes.stdout).results[0].stored, true);

		const getRes = spawnSync(process.execPath, [cli, "get-batch"], {
			input: JSON.stringify({ dir: cacheDir, items: [item] }),
			encoding: "utf8",
			windowsHide: true,
		});
		assert.equal(getRes.status, 0, getRes.stderr);
		const parsed = JSON.parse(getRes.stdout);
		assert.equal(parsed.results[0].hit, true);
		assert.equal(parsed.results[0].payload, '{"lines":["a","b"]}');
	} finally {
		fs.rmSync(dir, { recursive: true, force: true });
	}
});

test("quarterStepResidue reaches every creation residue in 0..3 SCALE -1.25 steps and falls back on BAD or kill switch", async () => {
	// Test all 4 starting residues x all 4 target residues -> 0..3 SCALE -1.25 steps, 0 restarts.
	for (let start = 0; start < 4; start++) {
		for (let target = 0; target < 4; target++) {
			let ticks = 240 + start;
			const scales = [];
			const activations = [];
			const sim = {
				async run(_client, script) {
					if (script.includes("DistributedGameTime")) return String(ticks / 240);
					const m = /SCALE\\t[^\\]+\\t([^\s"]+)/.exec(script);
					assert.ok(m, "expected SCALE request: " + script);
					scales.push(Number(m[1]));
					ticks += 5; // -1.25 = 5 quarters = +1 mod 4
					return "DONE\tok";
				},
			};
			const reached = await quarterStepResidue({ sim, targetResidue: target, activations, env: {} });
			assert.equal(reached, true, `start=${start} target=${target}`);
			const expected = (target - start + 4) % 4;
			assert.equal(scales.length, expected);
			assert.ok(scales.every(v => v === -1.25));
			assert.equal(ticks % 4, target);
		}
	}

	// Older simulator refusing -1.25 with BAD returns false so selectResidue falls back to restart roulette.
	const badSim = {
		async run(_client, script) {
			if (script.includes("DistributedGameTime")) return String(241 / 240);
			return "BAD\tunsupported scale";
		},
	};
	assert.equal(await quarterStepResidue({ sim: badSim, targetResidue: 3, activations: [], env: {} }), false);

	// Kill switch AV_SIM_QUARTER_STEP=0 skips quarter-stepping immediately without calling sim.run.
	let called = false;
	const unusedSim = { async run() { called = true; return "0"; } };
	assert.equal(await quarterStepResidue({ sim: unusedSim, targetResidue: 2, activations: [], env: { AV_SIM_QUARTER_STEP: "0" } }), false);
	assert.equal(called, false);
});

test("requestedSiblingResidues detects remaining residues from manifest or CLI and honors kill switch", () => {
	assert.deepEqual(
		requestedSiblingResidues({ creationResidue: 0, creationResidues: [0, 1, 2, 3], scratch: "/tmp/residue-0" }, [], {}),
		[1, 2, 3],
	);
	assert.deepEqual(
		requestedSiblingResidues({ creationResidue: 1, scratch: "/tmp/residue-1" }, ["node", "run.mjs", "capture", "--creation-residue", "0,1,2,3"], {}),
		[2, 3],
	);
	assert.deepEqual(
		requestedSiblingResidues({ creationResidue: 0, scratch: "/tmp/residue-0" }, ["node", "run.mjs", "capture", "--creation-residue=0,2,3"], {}),
		[2, 3],
	);
	assert.deepEqual(
		requestedSiblingResidues({ creationResidue: 3, scratch: "/tmp/residue-3" }, ["node", "run.mjs", "capture", "--creation-residue", "0,1,2,3"], {}),
		[],
	);
	// Kill switch, timing, trace, resumed, or non-residue scratch folder disable prefetch.
	assert.deepEqual(
		requestedSiblingResidues({ creationResidue: 0, creationResidues: [0, 1, 2, 3], scratch: "/tmp/residue-0" }, [], { AV_CAPTURE_CONCURRENT_RESIDUES: "0" }),
		[],
	);
	assert.deepEqual(
		requestedSiblingResidues({ creationResidue: 0, creationResidues: [0, 1, 2, 3], timing: true, scratch: "/tmp/residue-0" }, [], {}),
		[],
	);
	assert.deepEqual(
		requestedSiblingResidues({ creationResidue: 0, creationResidues: [0, 1, 2, 3], trace: true, scratch: "/tmp/residue-0" }, [], {}),
		[],
	);
	assert.deepEqual(
		requestedSiblingResidues({ creationResidue: 0, scratch: "/tmp/other" }, ["node", "run.mjs", "--creation-residue", "0,1,2,3"], {}),
		[],
	);
});
