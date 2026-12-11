#!/usr/bin/env node
import fs from "node:fs";
import path from "node:path";
import { execFileSync } from "node:child_process";
import { fileURLToPath } from "node:url";
import { generate } from "./generate.mjs";
import { evidence, feedback, goalFor, mechanismOf, owner, rank, reproduces } from "./rank.mjs";
import { limbNames, render } from "./render.mjs";
import { minimize } from "./reduce.mjs";
import { Harness, fixtureHashes, observedCreationResidue, read, sceneId, withRunLock, write } from "./harness.mjs";
import { here, digest } from "../scenario.mjs";

export const reductionVersion = digest(fs.readFileSync(new URL("./reduce.mjs", import.meta.url), "utf8").replace(/\r\n/g, "\n"));

const help = `node tools/physics/fuzz/run.mjs <round|minimize|promote|audit> --out <round directory> --r-engine <executable>
  generate  --seed <uint32> [--out <recorded round> | --weights <previous ranked.json>]
  round     --seed <first uint32> --count <number> [--weights <previous ranked.json>] [--recorded-only]
  minimize  [--limit <number of divergent seeds>] [--first <seed to reduce first>] [--recorded-only]
  promote   [--limit <number of distinct minimized scripts>]
  audit     --revision <commit used for the executable>          Recheck the named regressions
  --raw <shared truth cache>   Reuse validated Studio takes across rounds and builds
  --allow-legacy              Run the pre-solver pilot
  --batch <1..256>            Cases per shared capture session (one client)`;

function options(args) {
	const [command, ...argv] = args;
	if (!command || command === "help" || command === "--help") return null;
	if (!["generate", "round", "minimize", "promote", "audit"].includes(command)) throw new Error(help);
	const opt = { command, seed: 0, count: 200, batch: 24, limit: Infinity, allowLegacy: false };
	for (let i = 0; i < argv.length; i++) {
		const k = argv[i];
		if (k === "--allow-legacy") { opt.allowLegacy = true; continue; }
		if (k === "--recorded-only" && (command === "round" || command === "minimize")) { opt.recordedOnly = true; continue; }
		if (k === "--first" && command !== "minimize") throw new Error("--first selects a seed for minimize");
		if (!["--seed", "--count", "--batch", "--limit", "--first", "--out", "--r-engine", "--raw", "--weights", "--revision"].includes(k) ||
			!argv[i + 1] || argv[i + 1].startsWith("--")) throw new Error("Invalid option " + k);
		opt[k.slice(2).replace(/-(\w)/g, (_, c) => c.toUpperCase())] = argv[++i];
	}
	for (const [k, lo, hi] of [["batch", 1, 256], ["count", 1, 0x100000000], ["seed", 0, 0xffffffff], ["first", 0, 0xffffffff], ["limit", 1, 0x100000000]]) {
		if (k === "first" && opt.first === undefined) continue;
		if (k === "limit" && opt.limit === Infinity) continue;
		opt[k] = Number(opt[k]);
		if (!Number.isSafeInteger(opt[k]) || opt[k] < lo || opt[k] > hi) throw new Error("Invalid --" + k);
	}
	if (command === "round" && opt.seed + opt.count > 0x100000000) throw new Error("Seed range exceeds uint32");
	if (command !== "generate" && (!opt.out || !opt.rEngine)) throw new Error(help);
	if (command === "audit" && !/^[a-f\d]{7,40}$/.test(opt.revision ?? "")) throw new Error("Supply the source commit of the audit executable with --revision");
	return opt;
}

export function diverse(items, family = item => item.kind ?? item.scene.kind) {
	const groups = new Map(), order = [];
	for (const item of items) {
		const key = family(item);
		if (!groups.has(key)) groups.set(key, []);
		groups.get(key).push(item);
	}
	const queues = [...groups.values()];
	for (let i = 0; queues.some(q => q.length > i); i++) for (const q of queues) if (q[i]) order.push(q[i]);
	return order;
}

function round(h, opt) {
	const previous = opt.weights ? read(path.resolve(opt.weights)) : null;
	const weights = previous ? previous.nextWeights : {};
	if (!weights) throw new Error("The --weights file must be a ranked round");
	const file = path.join(h.out, "round.json");
	const existing = fs.existsSync(file) ? read(file) : null;
	const version = existing?.version ?? 2;
	const scenes = Array.from({ length: opt.count }, (_, i) => generate(opt.seed + i, weights, version));
	const recipe = { version, seed: opt.seed, count: opt.count, weights, ids: scenes.map(sceneId) };
	if (existing && JSON.stringify(existing) !== JSON.stringify(recipe)) throw new Error("Round directory already contains a different recipe; choose a fresh --out");
	write(file, recipe);
	const records = new Map();
	const save = () => {
		const rows = rank([...records.values()].map(({ row, scene }) => ({ ...row, name: "seed-" + scene.seed })));
		const lookup = new Map([...records.values()].map(({ scene }) => ["seed-" + scene.seed, scene]));
		for (const item of rows) {
			const s = lookup.get(item.name);
			Object.assign(item, { seed: s.seed, kind: s.kind, id: sceneId(s) });
		}
		const output = { ...h.info, recipe: "round.json", requested: scenes.length, scored: rows.filter(r => r.status !== "error").length,
			missingOrExtra: rows.filter(r => r.missing || r.extra).sort((a,b) => b.missing + b.extra - a.missing - a.extra).map(r => r.name),
			...feedback(rows, previous?.history ?? (previous ? feedback(previous.rows).history : {})), rows };
		write(path.join(h.dir, "ranked.json"), output);
		write(path.join(h.campaign, "ranked.json"), output);
		return output;
	};
	for (let i = 0; i < scenes.length; i += h.batch) {
		const batch = scenes.slice(i, i + h.batch), rows = h.measure(batch, opt.recordedOnly);
		batch.forEach((s, j) => records.set(s.seed, { row: rows[j], scene: s }));
		const result = save();
		console.log(`Ranked ${result.scored}/${scenes.length} seeds against ${h.info.engine}.`);
	}
	const result = save();
	if (result.scored !== scenes.length) throw new Error(`${scenes.length - result.scored} seeds need valid paired captures or a successful r-engine run. Resume this round to retry.`);
}

export function selectReductions(ranked, recipe, opt) {
	const failed = ranked.rows.filter(r => r.status === "diverged");
	if (Number.isFinite(opt.limit)) {
		const cost = new Map(failed.map(r => [r.seed, generate(r.seed, recipe.weights, recipe.version)]));
		failed.sort((a, b) => cost.get(a.seed).frames - cost.get(b.seed).frames ||
			cost.get(a.seed).parts.length - cost.get(b.seed).parts.length || b.severity - a.severity);
	}
	const ordered = diverse(failed);
	if (opt.first !== undefined) {
		const index = ordered.findIndex(r => r.seed === opt.first);
		if (index < 0) throw new Error("Seed " + opt.first + " has no measured divergence in this round");
		ordered.unshift(...ordered.splice(index, 1));
	}
	return ordered.slice(0, opt.limit);
}

function started(h, opt) {
	const recipe = read(path.join(h.out, "round.json")), ranked = read(path.join(h.dir, "ranked.json"));
	if (ranked.build !== h.info.build || ranked.preludeHash !== h.info.preludeHash) throw new Error("Rescore the round on the selected build");
	const selected = selectReductions(ranked, recipe, opt);
	const dir = path.join(h.dir, "reductions");
	fs.mkdirSync(dir, { recursive: true });
	const cases = selected.map(r => {
		const file = path.join(dir, r.name + ".json");
		const scene = generate(r.seed, recipe.weights, recipe.version);
		if (sceneId(scene) !== r.id) throw new Error("Generator changed since seed " + r.seed + " was measured");
		const saved = fs.existsSync(file) ? read(file) : null;
		if (saved && saved.original !== r.id) throw new Error("Reduction checkpoint has a different original for " + r.name);
		if (saved?.reductionVersion === reductionVersion) return saved;
		const row = h.measure([scene], true)[0], target = goalFor(row);
		if (!target) throw new Error("Missing difference witness for " + r.name);
		const creationResidue = observedCreationResidue(row, target.side);
		if (saved) {
			if ((saved.creationResidue ?? null) === creationResidue) {
				Object.assign(saved, { reductionVersion, creationResidue, done: false, pending: null });
				return saved;
			}
			// Old searches could reject an edit on a different native phase. Retain the checkpoint
			// and replay from the original, including edits that previously fell below the cutoff.
			const prior = path.join(dir, "previous", saved.reductionVersion ?? "unversioned", r.name + ".json");
			if (!fs.existsSync(prior)) write(prior, saved);
		}
		return { seed: r.seed, kind: r.kind, original: r.id, reductionVersion, creationResidue, scene, target, row, steps: 0, trials: 0, done: false };
	});
	return { dir, cases, recipe };
}

async function shrink(h, opt) {
	const { dir, cases } = started(h, opt);
	const saved = new Map();
	const checkpoint = () => {
		for (const c of cases) {
			const state = [sceneId(c.scene), c.trials, c.done, c.pending].join("/");
			if (saved.get(c) === state) continue;
			write(path.join(dir, "seed-" + c.seed + ".json"), c); saved.set(c, state);
		}
	};
	checkpoint();
	await minimize(cases, (scenes, phase) => h.measure(scenes, opt.recordedOnly, phase), checkpoint, h.batch);
	const done = cases.filter(c => c.done).length;
	const unstable = cases.filter(c => c.unstableOriginal).length;
	console.log(`${done}/${cases.length} seeds reached a one-step minimum for the recorded witness.`);
	if (unstable) console.log(`${unstable} original witnesses also fell below the cutoff in independent captures.`);
	if (done + unstable < cases.length) throw new Error("Some smaller candidates still need measurements; resume minimize");
}

export function originatingSeeds(cases, row) {
	const findings = evidence(row);
	return cases.map(c => ({ seed: c.seed, source: c.original, owner: owner(c.scene, c.target), target: c.target.key,
		reproduced: reproduces(row, c.target), finding: findings.find(f => f.key === c.target.key) ?? null }));
}

export function reconsider(c, original, originalRow, measurement) {
	const row = measurement?.row;
	if (!row || row.status === "error" || !(row.takes >= 2) || reproduces(row, c.target)) return false;
	if (c.creationResidue != null && observedCreationResidue(row, c.target.side) !== c.creationResidue) return false;
	if (sceneId(original) !== c.original || !reproduces(originalRow, c.target)) throw new Error("Could not recover the original signed witness for seed " + c.seed);
	const failed = sceneId(c.scene);
	c.rejectedSources ??= {};
	c.rejectedSources[failed] = { source: measurement.source, fixture: measurement.fixture, cache: measurement.cache,
		status: row.status, takes: row.takes, finding: evidence(row).find(f => f.key === c.target.key) ?? null };
	c.scene = original; c.row = originalRow; c.steps = 0; c.done = false;
	c.unstableOriginal = Boolean(c.rejectedSources[c.original]);
	c.pending = c.unstableOriginal ? "original witness varies across native captures" : "resume from original after independent capture";
	return true;
}

function promote(h, opt) {
	const { dir, recipe } = started(h, { ...opt, limit: 1 });
	const results = fs.readdirSync(dir).filter(f => /^seed-\d+\.json$/.test(f)).map(f => read(path.join(dir, f)))
		.filter(c => c.done && c.reductionVersion === reductionVersion);
	const origins = new Map(), cases = [];
	const keyFor = c => c.creationResidue == null ? c.identity : [c.identity, c.target.side, c.creationResidue].join("/");
	const bySize = (a, b) => a.scene.parts.length - b.scene.parts.length || a.scene.frames - b.scene.frames || a.seed - b.seed;
	for (const c of diverse(results.sort(bySize), c => mechanismOf(c.scene))) {
		// Different seed families can reduce to the same physics. Ignore the diagnostic family tag when deduplicating.
		const identity = digest(render({ ...c.scene, kind: "reduced" }));
		const key = keyFor({ ...c, identity });
		const related = origins.get(key);
		if (related) { related.push(c); continue; }
		origins.set(key, [c]);
		const mechanism = mechanismOf(c.scene);
		const name = mechanism.replace(/([a-z])([A-Z])/g, "$1-$2").toLowerCase() + "-" + c.seed;
		cases.push({ ...c, name, identity });
	}
	if (!cases.length) throw new Error("No measured minima available for promotion");
	const receipt = path.join(h.dir, "confirmed.json");
	const earlier = fs.existsSync(receipt) ? read(receipt).cases : [];
	const verified = earlier.filter(c => {
		const expected = path.join(here, "expected", c.name + ".json"), source = path.join(here, "scenarios", c.name + ".luau");
		return fs.existsSync(expected) && fs.existsSync(source) && fixtureHashes(fs.readFileSync(expected, "utf8")).includes(c.fixture) &&
			digest(fs.readFileSync(source, "utf8").replace(/\r\n/g, "\n")) === c.id;
	});
	const legacy = verified.filter(c => !Object.hasOwn(c, "creationResidue"));
	if (legacy.length) {
		const report = h.scoreNamed(legacy.map(c => c.name), "confirmed-phases");
		for (const c of legacy) {
			const row = report.rows.find(r => r.name === c.name);
			if (!row || row.status === "error") throw new Error("Cannot verify the original confirmation for " + c.name);
			c.creationResidue = observedCreationResidue(row, c.target.side);
			if (!c.identity) {
				const source = fs.readFileSync(path.join(here, "scenarios", c.name + ".luau"), "utf8").replace(/\r\n/g, "\n");
				c.identity = digest(source.replace(/^(-- physics:[^\n]*? tags=fuzz,)[^, ]+/, "$1reduced"));
			}
		}
	}
	const already = new Set(verified.map(keyFor)), rejected = [];
	const checkpoint = () => {
		const catalog = { ...h.info, reductionVersion, cases: verified, rejected };
		write(receipt, catalog);
		write(path.join(h.campaign, "regressions.json"), catalog);
	};
	const pending = cases.filter(c => !already.has(keyFor(c)));
	for (const c of pending) {
		const file = path.join(here, "expected", "fuzz", c.name + ".json");
		if (fs.existsSync(file)) {
			const phase = c.creationResidue == null ? "mixed" : "r" + c.creationResidue;
			c.name += "-" + phase + "-" + sceneId(c.scene).slice(0, 8);
		}
	}
	const reconsiderOrigins = (group, sample) => {
		if (!sample) return;
		for (const origin of group) {
			if (!origin.done || reproduces(sample.row, origin.target)) continue;
			const original = generate(origin.seed, recipe.weights, recipe.version);
			if (reconsider(origin, original, h.measure([original], true)[0], sample)) write(path.join(dir, "seed-" + origin.seed + ".json"), origin);
		}
	};
	for (let i = 0; i < pending.length && verified.length < opt.limit;) {
		const batch = pending.slice(i, i + Math.min(h.batch, opt.limit - verified.length));
		i += batch.length;
		const report = h.publish(batch);
		rejected.push(...report.rejected);
		for (const c of batch) {
			const row = report.rows.find(r => r.name === "fuzz/" + c.name);
			const fixture = row && fixtureHashes(fs.readFileSync(path.join(here, "expected", row.name + ".json"), "utf8"))[0];
			const sample = row ? { row, fixture, source: sceneId(c.scene), cache: report.confirmationCache }
				: report.rejected.find(r => r.name === "fuzz/" + c.name)?.measurement;
			reconsiderOrigins(origins.get(keyFor(c)), sample);
			if (!row) continue;
			verified.push({ name: row.name, seed: c.seed, kind: c.kind, id: sceneId(c.scene), identity: c.identity, owner: owner(c.scene, c.target),
				mechanism: mechanismOf(c.scene), parts: c.scene.parts.length + (c.scene.walker ? 2 + (c.scene.walker.limbs ?? limbNames).length : 0),
				frames: c.scene.frames, steps: c.steps, trials: c.trials, takes: row.takes,
				fixture, confirmationCache: report.confirmationCache, creationResidue: c.creationResidue ?? null,
				target: c.target, finding: evidence(row).find(f => f.key === c.target.key) });
		}
		checkpoint();
	}
	// Several seeds can reduce to the same script and expose different symptoms. Check each
	// original witness on the named fixture, including seeds reduced after it was published.
	const unsummarized = verified.filter(v => (origins.get(keyFor(v)) ?? []).some(c => !v.origins?.some(o => o.seed === c.seed)));
	for (let i = 0; i < unsummarized.length; i += h.batch) {
		const batch = unsummarized.slice(i, i + h.batch);
		const report = h.scoreNamed(batch.map(v => v.name), "origins");
		for (const v of batch) {
			const row = report.rows.find(r => r.name === v.name);
			if (!row || row.status === "error") throw new Error("Cannot verify originating seeds for " + v.name);
			const related = origins.get(keyFor(v));
			v.origins = originatingSeeds(related, row);
			reconsiderOrigins(related, { row, fixture: v.fixture, source: v.id, cache: v.confirmationCache });
		}
		checkpoint();
	}
	console.log(`Confirmed ${verified.length} named regressions with fresh paired takes.`);
	if (rejected.length && verified.length < Math.min(cases.length, opt.limit)) throw new Error(`${rejected.length} minima await independent confirmation`);
}

function audit(h, opt) {
	const phaseCatalog = path.join(h.campaign, "regressions.json");
	const catalog = read(fs.existsSync(phaseCatalog) ? phaseCatalog : path.join(h.out, "regressions.json")).cases;
	const commit = rev => execFileSync("git", ["rev-parse", "--verify", rev], { cwd: path.resolve(here, "../.."),
		encoding: "utf8", windowsHide: true }).trim();
	const revision = commit(opt.revision + "^{commit}"), parent = commit(revision + "^1");
	const dir = path.join(h.campaign, "audits");
	fs.mkdirSync(dir, { recursive: true });
	const priorFile = path.join(dir, parent + ".json"), prior = fs.existsSync(priorFile) ? read(priorFile) : null;
	const cases = [];
	for (let i = 0; i < catalog.length; i += h.batch) {
		const batch = catalog.slice(i, i + h.batch);
		const report = h.scoreNamed(batch.map(c => c.name), "audit");
		for (const c of batch) {
			const row = report.rows.find(r => r.name === c.name);
			if (!row) throw new Error("Missing audit row for " + c.name);
			const target = c.target ?? c.finding;
			const measured = evidence(row).find(w => w.key === target.key);
			const ref = path.join(here, "expected", c.name + ".json");
			const hashes = fs.existsSync(ref) ? fixtureHashes(fs.readFileSync(ref, "utf8")) : [];
			const fixture = hashes[0] ?? null;
			const status = row.status === "error" || !fixture || read(ref).scenarioHash !== c.id ? "unmeasured" : reproduces(row, target) ? "open" :
				row.status === "diverged" ? "different witness" : "passing";
			const before = prior?.runnerVersion === h.info.runnerVersion && prior.cases.find(old =>
				old.name === c.name && old.id === c.id && old.targetKey === target.key && hashes.includes(old.fixture));
			const fixedBy = status === "passing" && before?.status === "open" ? revision :
				status === "passing" && before?.status === "passing" ? before.fixedBy : null;
			cases.push({ name: c.name, owner: c.owner, id: c.id, targetKey: target.key, fixture, status, fixedBy, error: row.error, measured });
		}
	}
	write(path.join(dir, revision + ".json"), { ...h.info, revision, parent, cases });
	console.log(`${cases.length} named regressions checked at ${revision.slice(0, 12)}; ${cases.filter(c => c.status === "open").length} open.`);
	if (cases.some(c => c.status === "unmeasured")) throw new Error("At least one named regression lacks a valid score");
}

export async function main(args) {
	const opt = options(args);
	if (!opt) { console.log(help); return; }
	if (opt.command === "generate") {
		if (opt.out && opt.weights) throw new Error("Choose a recorded round or a weights file");
		const recipe = opt.out ? read(path.resolve(opt.out, "round.json")) : null;
		const weights = recipe?.weights ?? (opt.weights ? read(path.resolve(opt.weights)).nextWeights : {});
		process.stdout.write(render(generate(opt.seed, weights, recipe?.version)));
		return;
	}
	const h = new Harness(opt.out, opt.rEngine, opt.allowLegacy, opt.raw, opt.batch);
	await withRunLock(h.out, !opt.recordedOnly && opt.command !== "audit", async () => {
		h.identify();
		if (opt.command === "round") round(h, opt);
		else if (opt.command === "minimize") await shrink(h, opt);
		else if (opt.command === "promote") promote(h, opt);
		else audit(h, opt);
	});
}
if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
	main(process.argv.slice(2)).catch(err => { console.error(err.message); process.exitCode = 1; });
}
