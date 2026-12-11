import assert from "node:assert/strict";
import fs from "node:fs";
import test from "node:test";
import { generate, shapes } from "./generate.mjs";
import { mechanisms } from "./mechanisms.mjs";
import { render } from "./render.mjs";
import { rank, goalFor, reproduces, feedback, owner } from "./rank.mjs";
import { reductions, minimize } from "./reduce.mjs";
import { Harness, fixtureHashes, hasNativePair, observedCreationResidue, sceneId, withRunLock } from "./harness.mjs";
import { originatingSeeds, reconsider, selectReductions } from "./run.mjs";
import { compare, parseTrace } from "../trace.mjs";
import { digest } from "../scenario.mjs";

test("fixture receipts survive Git checkout line endings and reject changed references", () => {
	const lf = '[1,2]\n', crlf = '[1,2]\r\n';
	const hashes = fixtureHashes(lf);
	assert.deepEqual(fixtureHashes(crlf), hashes);
	assert.equal(hashes[0], digest(lf));
	assert.ok(hashes.includes(digest(crlf)));
	assert.ok(!hashes.includes(digest('[1,3]\n')));
});

test("a native pair is reusable after an r-engine error only at its recorded role and residue", () => {
	const take = (side, worldPhase) => ({ [side]: { birth: { sessionId: "studio", worldPhase } } });
	const r0 = { side: "client", residue: 0 };
	const a = take("client", 0), b = take("client", 0);
	assert.ok(hasNativePair([a, b], r0));
	assert.equal(hasNativePair([a], r0), false);
	assert.equal(hasNativePair([a, take("client", 1)], r0), false);
	assert.equal(hasNativePair([a, take("server", 0)], r0), false);
	assert.equal(hasNativePair([a, { client: {} }], r0), false);
	assert.ok(hasNativePair([a, take("client", 1)], null));
});

test("overlapping replays cannot write to the same checkout or round", async () => {
	await withRunLock(".", false, async () => {
		await assert.rejects(withRunLock(".", false, () => assert.fail("overlapping replay started")), /another physics fuzz runner/i);
	});
	assert.equal(await withRunLock(".", false, () => "available"), "available");
});

test("scores and audit histories are specific to the replay clock", t => {
	t.mock.method(fs, "mkdirSync", () => {});
	const make = (key, value) => {
		const previous = process.env[key];
		try {
			process.env[key] = value;
			return new Harness(".", import.meta.filename, false);
		} finally {
			if (previous === undefined) delete process.env[key];
			else process.env[key] = previous;
		}
	};
	const five = make("R_ENGINE_PHYSICS_BIRTH_TICKS", "5"), seven = make("R_ENGINE_PHYSICS_BIRTH_TICKS", "7");
	const zero = make("R_ENGINE_PHYSICS_WORLD_PHASE", "0");
	assert.equal(zero.clockInputs.R_ENGINE_PHYSICS_WORLD_PHASE, "0");
	assert.notEqual(five.dir, seven.dir);
	assert.notEqual(five.campaign, seven.campaign);
	assert.notEqual(five.cacheKey, zero.cacheKey);
});

test("the first 200 seeds cover every shape, creatable joint and mover, and the same inputs produce the same script", () => {
	const scenes = Array.from({ length: 200 }, (_, i) => generate(i));
	assert.deepEqual(new Set(scenes.map(s => s.kind)), new Set(mechanisms));
	assert.deepEqual(new Set(scenes.flatMap(s => s.parts.map(p => p.shape))), new Set(shapes));
	assert.equal(new Set(scenes.map(sceneId)).size, scenes.length);
	const dimensions = scenes.flatMap(s => s.parts.flatMap(p => p.size));
	assert.equal(Math.min(...dimensions), 0.2); assert.equal(Math.max(...dimensions), 200);
	assert.ok(scenes.some(s => s.parts.length >= 32)); assert.ok(scenes.some(s => s.parts.length === 1));
	const api = JSON.parse(fs.readFileSync(new URL("../../../data/reflection.json", import.meta.url), "utf8"));
	const classes = new Map(api.classes.map(c => [c.name, c]));
	const derived = (c, root) => c && (c.name === root || derived(classes.get(c.superclass), root));
	const all = api.classes.filter(c => c.permits?.New && (derived(c, "Constraint") || derived(c, "BodyMover")));
	for (const c of all) assert.ok(mechanisms.includes(c.name), c.name);
	const enums = new Map(api.enums.map(e => [e.name, new Set(e.items.map(i => i.name))]));
	for (const s of scenes) {
		assert.equal(render(s), render(generate(s.seed)));
		assert.match(render(s), /^-- physics: frames=\d+ context=(server|client) /);
		assert.ok(s.frames >= 1 && s.frames < 300);
		for (const p of s.parts) {
			assert.ok(p.size.every(n => n >= 0.2 && n <= 200));
			assert.ok(enums.get("Material").has(p.material));
		}
		for (const l of s.links) for (const [k, x] of Object.entries(l.props)) {
			let c = classes.get(l.className);
			while (c && !c.properties.some(p => p.name === k)) c = classes.get(c.superclass);
			assert.ok(c, l.className + "." + k);
			if (typeof x === "string") {
				const [, type, name] = x.split(".");
				assert.ok(enums.get(type)?.has(name), x);
			}
		}
	}
	assert.throws(() => generate(-1)); assert.throws(() => generate(0x100000000));
	assert.throws(() => generate(0, { notAClass: 3 }));
});

function comparison(actual, refs, { events = [], takes = [[], []], frames = 2, chaotic = false } = {}) {
	function trace(x, when) {
		const lines = Array.from({ length: frames + 1 }, (_, f) => `f${f} body ${x} 0 0 0 0 0 1 0 0 0 0 0 0`);
		lines.push(...when.map(f => "e" + f + " touch floor"), `n${frames} body.motion ${x} 0 0 0 0 0 0 0 0`);
		lines.push("PH-END " + lines.length);
		return parseTrace(lines.join("\n"), frames);
	}
	const side = compare({ frames, tags: new Set(chaotic ? ["chaotic"] : []) }, trace(actual, events), refs.map((r, i) => trace(r, takes[i])));
	return { name: "test", status: side.status, takes: refs.length, frames, sides: { server: side } };
}

test("a recorded version-one seed keeps its source hash while new scenes use the harness trace", () => {
	assert.equal(sceneId(generate(0, {}, 1)), "bd8f28bf3567a7d4b71f2cfe854685d2e9e96f8c4fbe951bf69a754a7c6aef77");
	assert.match(render(generate(0, {}, 1)), /body\.motion/);
	assert.doesNotMatch(render(generate(0)), /body\.motion/);
	assert.throws(() => generate(0, {}, 3));
});

test("fresh confirmation requests the creation residue observed on every search take", () => {
	const group = (worldPhase, takes) => ({ worldPhase, takes, effective: { scheduleConfirmed: true, measuredWorldPhase: worldPhase } });
	const row = (groups, coverage = "full") => ({ takes: 2, sides: { server: { birthPhase: { groups, coverage } } } });
	assert.equal(observedCreationResidue(row([group(2, [1, 2])]), "server"), 2);
	assert.equal(observedCreationResidue(row([group(0, [1]), group(0, [2])]), "server"), 0);
	assert.equal(observedCreationResidue(row([group(2, [1]), group(1, [2])]), "server"), null);
	assert.equal(observedCreationResidue(row([group(2, [1])]), "server"), null);
	assert.equal(observedCreationResidue(row([group(2, [1, 2])], "partial"), "server"), null);
	assert.equal(observedCreationResidue(row([{ worldPhase: 2, takes: [1, 2] }]), "server"), null);
	assert.equal(observedCreationResidue(row([group(2, [1, 2])]), "client"), null);
});

test("an independent pair below the cutoff reopens the search and keeps the failed edit out", async () => {
	const original = { seed: 195, kind: "flight", context: "server", frames: 1, gravity: 10, links: [],
		parts: [{ id: "body", shape: "Block", size: [1, 1, 1], pos: [0, 0, 0], angles: [0, 0, 0], collide: true, touch: true, trace: true }] };
	const smaller = { ...original, gravity: 5 }, originalRow = comparison(0, [9.42069721, 9.42069721]);
	const search = comparison(0, [1.07108521, 1.07108521]), fresh = comparison(0, [0.892704546, 0.892704546]);
	const c = { seed: 195, original: sceneId(original), scene: smaller, row: search, target: goalFor(originalRow), steps: 1, trials: 1, done: true };
	const sample = { source: sceneId(smaller), row: fresh, cache: "second-session", fixture: "paired-fixture" };
	assert.equal(reconsider(c, original, originalRow, { ...sample, row: { status: "error" } }), false);
	assert.equal(reconsider(c, original, originalRow, { ...sample, row: search }), false);
	assert.equal(reconsider(c, original, originalRow, sample), true);
	assert.equal(c.scene, original);
	assert.deepEqual(c.rejectedSources[sceneId(smaller)].finding.roblox, [0.892704546, 0.892704546]);
	await minimize([c], scenes => scenes.map(s => {
		assert.notEqual(sceneId(s), sceneId(smaller));
		return s.gravity >= 5 ? search : comparison(0, [0, 0]);
	}), () => {}, 8);
	assert.equal(c.done, true); assert.equal(c.scene.gravity, 6);
	c.scene = original;
	assert.equal(reconsider(c, original, originalRow, { ...sample, source: sceneId(original) }), true);
	assert.equal(c.unstableOriginal, true);
	await minimize([c], () => { throw new Error("An independently varying original cannot be a confirmed minimum"); }, () => {}, 8);
	assert.equal(c.done, false);
});

test("one requested seed leads a bounded reduction batch and keeps the remaining order", () => {
	const recipe = { version: 1, weights: {} };
	const rows = [41, 63, 74, 108].map(seed => ({ seed, kind: generate(seed).kind, status: "diverged", severity: seed }));
	rows.push({ seed: 125, status: "error" });
	const original = selectReductions({ rows }, recipe, { limit: 3 }).map(r => r.seed);
	assert.ok(!original.includes(108));
	assert.deepEqual(selectReductions({ rows }, recipe, { limit: 3, first: 108 }).map(r => r.seed), [108, ...original.slice(0, 2)]);
	assert.deepEqual(selectReductions({ rows }, recipe, { limit: 1, first: 108 }).map(r => r.seed), [108]);
	assert.throws(() => selectReductions({ rows }, recipe, { limit: 1, first: 125 }), /no measured divergence/);
});

test("component peaks from the harness retain the signed witness and take order", () => {
	for (const chaotic of [false, true]) {
		const row = comparison(-3, [0, 2], { chaotic });
		const side = row.sides.server;
		side.notes = [];
		side.items.body.componentExcess = { px: { component: "px", rEngine: -3, roblox: [2, 0], excess: -3, frame: 1 } };
		const witness = rank([row])[0].findings.find(f => f.field === "sample px");
		if (chaotic) assert.equal(witness, undefined);
		else assert.deepEqual([witness.frame, witness.direction, witness.excess, witness.severity, ...witness.roblox], [1, -1, 3, 1.5, 2, 0]);
	}
});

test("rotation uses the stated native anchor and each role keeps its own observation", () => {
	const pose = degrees => [0, 0, 0, 0, 0, Math.sin(degrees * Math.PI / 360), Math.cos(degrees * Math.PI / 360), 0, 0, 0, 0, 0, 0];
	const side = first => ({ notes: [], items: {}, eventDetails: [], first: { label: "body", frame: 1, ...first } });
	const sides = {
		client: side({ field: "pose and velocities", outside: ["rotation"], rEngine: pose(-30), roblox: [pose(0), pose(10)] }),
		server: side({ field: "presence", rEngine: false, roblox: [true, true] }),
	};
	const [row] = rank([{ name: "rotation", status: "diverged", frames: 1, takes: 2, sides }]);
	const angle = row.findings.find(f => f.field === "first rotation");
	assert.equal(angle.referenceTake, 2);
	assert.deepEqual(angle.roblox.map(Math.round), [10, 0]);
	assert.equal(Math.round(angle.actual), 40);
	assert.equal(Math.round(angle.excess), 30);
	assert.equal(row.findings.find(f => f.field === "presence").side, "server");
});

test("rank signed endpoint excess against both takes and event counts against their range", () => {
	const inside = comparison(0.6, [0, 1], { events: [1], takes: [[1, 2], []] });
	assert.equal(inside.status, "within-spread");
	assert.equal(rank([inside])[0].missing, 0);
	const row = comparison(1.5, [0, 1], { events: [], takes: [[1, 2], [1]] });
	const [r] = rank([row]);
	assert.equal(r.missing, 1); assert.equal(r.extra, 0);
	const f = r.findings.find(w => w.field === "sample px");
	assert.deepEqual([f.actual, ...f.roblox, f.excess, f.severity], [1.5, 0, 1, 0.5, 0.5]);
	assert.equal(goalFor(row).unit, "events");
	assert.equal(rank([comparison(0, [0, 0], { events: [0, 1, 2], takes: [[2], [0, 2]] })])[0].extra, 1);
	assert.equal(rank([{ ...row, status: "error", error: "missing truth" }])[0].findings.length, 0);
});

test("an ending inside the combined range can fall outside its observed class", () => {
	const row = comparison(6, [0, 10]);
	const witness = rank([row])[0].findings.find(f => f.field === "x");
	assert.equal(row.status, "diverged");
	assert.deepEqual([witness.actual, witness.roblox, witness.comparedTakes, witness.direction, witness.excess],
		[6, [0, 10], [2], -1, 4]);
});

test("reduction preserves direction, observation and a measurable fraction of the original error", () => {
	const target = goalFor(comparison(12, [0, 0]));
	assert.equal(target.field, "sample px");
	assert.ok(reproduces(comparison(1, [0, 0]), target));
	assert.ok(!reproduces(comparison(-12, [0, 0]), target));
	assert.ok(!reproduces(comparison(0.00001, [0, 0]), target));
	assert.ok(!reproduces({ status: "error" }, target));
});

test("seeds sharing a minimum keep independent witnesses against its confirmed pair", () => {
	const scene = generate(0), pair = comparison(12, [0, 0]);
	const candidates = [goalFor(pair), goalFor(comparison(-12, [0, 0]))].map((target, i) =>
		({ seed: i, original: String(i), scene, target }));
	const [same, opposite] = originatingSeeds(candidates, pair);
	assert.deepEqual([same.seed, same.reproduced, same.finding.excess], [0, true, 12]);
	assert.deepEqual([opposite.seed, opposite.reproduced, opposite.finding], [1, false, null]);
});

test("the largest Roblox spread on another frame cannot hide a local excursion", () => {
	function trace(xs) {
		const lines = [];
		for (const [f, x] of xs.entries()) {
			lines.push(`f${f} body 0 0 0 0 0 0 1 ${x} 0 0 0 0 0`);
			if (f > 0) lines.push(`n${f} body.motion 0 0 0 ${x} 0 0 0 0 0`);
		}
		lines.push("PH-END " + lines.length);
		return parseTrace(lines.join("\n"), xs.length - 1);
	}
	const side = compare({ frames: 3, tags: new Set() }, trace([0, 0, 4, 1]), [trace([0, -100, 1, 1]), trace([0, 100, 1, 1])]);
	assert.ok(side.max.linear < side.spread.linear);
	const [row] = rank([{ name: "test", frames: 3, takes: 2, status: side.status, sides: { client: side } }]);
	const witness = row.findings.find(f => f.field === "sample vx");
	assert.deepEqual([witness.frame, witness.excess, ...witness.roblox], [2, 3, 1, 1]);
});

test("dropping bodies removes referring constraints, and no proposed case loses all witnesses", () => {
	for (const seed of [0, 4, 5, 7, 11, 12, 16, 29]) {
		const s = generate(seed);
		for (const candidate of reductions(s, { label: "body" })) {
			const ids = new Set(candidate.parts.map(p => p.id));
			assert.ok(candidate.walker || candidate.parts.some(p => p.trace));
			for (const l of candidate.links) assert.ok(ids.has(l.a) && (!l.b || ids.has(l.b)));
			assert.ok(candidate.frames <= s.frames && candidate.frames >= 1);
		}
	}
});

test("delta debugging verifies a minimum and leaves inconclusive candidates pending", async () => {
	const s = generate(1), target = goalFor(comparison(4, [0, 0]));
	const caseFor = () => ({ scene: s, target, row: comparison(4, [0, 0]), trials: 0, steps: 0 });
	const physical = scene => scene.parts.some(p => p.id === "floor") && scene.frames >= 3;
	const accepted = [caseFor()];
	await minimize(accepted, scenes => scenes.map(x => comparison(physical(x) ? 4 : 0, [0, 0])), () => {}, 8);
	const [c] = accepted;
	assert.ok(c.done && c.steps > 0);
	assert.equal(c.scene.frames, 3);
	assert.ok([...reductions(c.scene, target)].every(x => !physical(x)));
	assert.equal(owner(c.scene, target), "COLLIDE");
	const contact = (left, right) => ({ links: [], parts: [left, right].map(shape => ({ shape, collide: true })) });
	assert.equal(owner(contact("Block", "Ball"), target), "CORE");
	assert.equal(owner(contact("Ball", "Wedge"), target), "COLLIDE");
	const failed = [caseFor()];
	await minimize(failed, scenes => scenes.map(() => ({ status: "error" })), () => {}, 8);
	assert.equal(failed[0].done, false); assert.equal(failed[0].pending, "unmeasured reduction");
});

test("a gravity-dependent witness reduces to a smaller nonzero acceleration", async () => {
	const scene = generate(195, {}, 1), row = comparison(4, [0, 0]);
	const state = { scene, row, target: goalFor(row), trials: 0, steps: 0 };
	await minimize([state], scenes => scenes.map(s => comparison(s.gravity >= 10 ? 4 : 0, [0, 0])), () => {}, 32);
	assert.equal(scene.gravity, 96);
	assert.equal(state.scene.gravity, 10);
	assert.ok(state.done);
});

test("reduction edits stay with their original creation residue and observing role", async () => {
	const original = comparison(4, [0, 0]), matched = comparison(0, [0, 0]);
	const inputs = [[0, "server"], [2, "server"], [2, "client"], [null, "client"]];
	const cases = inputs.map(([residue, side], seed) => ({
		scene: { seed, kind: "flight", context: side, frames: 1, gravity: 2, links: [],
			parts: [{ id: "body", shape: "Block", size: [1, 1, 1], pos: [0, 0, 0], angles: [0, 0, 0], trace: true }] },
		target: { ...goalFor(original), side }, creationResidue: residue, row: original, trials: 0, steps: 0,
	}));
	const measured = new Set();
	await minimize(cases, (scenes, phase) => scenes.map(s => {
		const [residue, side] = inputs[s.seed];
		assert.deepEqual(phase, residue == null ? null : { side, residue });
		measured.add(s.seed);
		return matched;
	}), () => {}, 8);
	assert.equal(measured.size, cases.length);
	assert.ok(cases.every(c => c.done && c.steps === 0));
});

test("shorter edit lists leave their remaining capture slots to other seeds", async () => {
	const row = comparison(4, [0, 0]), target = goalFor(row);
	const cases = [60, 54].map(seed => ({ scene: generate(seed, {}, 1), row, target, trials: 0, steps: 0 }));
	const lengths = cases.map(c => [...reductions(c.scene, target)].length);
	assert.ok(lengths[0] < 16 && lengths[0] + lengths[1] > 32);
	const batches = [];
	const matched = comparison(0, [0, 0]);
	await minimize(cases, scenes => {
		batches.push(scenes.length);
		return scenes.map(() => matched);
	}, () => {}, 32);
	assert.equal(batches[0], 32);
	assert.equal(batches.reduce((a, b) => a + b, 0), lengths[0] + lengths[1]);
	assert.ok(cases.every(c => c.done));
});

test("feedback increases sampling for failed physics results while retaining full coverage", () => {
	const { nextWeights: weights, history } = feedback([{ kind: "drop", status: "diverged" }, { kind: "drop", status: "diverged" },
		{ kind: "walk", status: "exact" }, { kind: "walk", status: "error" }]);
	assert.equal(weights.drop, 4); assert.equal(weights.walk, 0);
	const selection = Array.from({ length: mechanisms.length + 4 }, (_, i) => generate(i, weights).kind);
	assert.deepEqual(new Set(selection), new Set(mechanisms));
	assert.equal(selection.filter(k => k === "drop").length, 5);
	assert.deepEqual(feedback([{ kind: "drop", status: "exact" }], history).history.drop, [2, 3]);
});
