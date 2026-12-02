import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import net from "node:net";
import { spawnSync } from "node:child_process";
import { createHash, randomUUID } from "node:crypto";
import { here, preludeHash, scenariosDirect } from "../scenario.mjs";
import { atomic, readTruth } from "../truth.mjs";
import { render } from "./render.mjs";
import { reproduces } from "./rank.mjs";

const root = path.resolve(here, "../..");
const group = "fuzz-work";
const hash = text => createHash("sha256").update(text).digest("hex");
export const read = file => JSON.parse(fs.readFileSync(file, "utf8"));
export const write = (file, data) => atomic(file, JSON.stringify(data) + "\n");
// Older receipts hashed the checkout bytes. Accept either Git line ending when reading them.
export function fixtureHashes(text) {
	const lf = text.replaceAll("\r\n", "\n");
	return [hash(lf), hash(lf.replaceAll("\n", "\r\n"))];
}

export function observedCreationResidue(row, side) {
	const phase = row?.sides?.[side]?.birthPhase;
	if (phase?.coverage !== "full" || !phase.groups?.length) return null;
	const residue = phase.groups[0].worldPhase;
	if (![0, 1, 2, 3].includes(residue) || phase.groups.some(g => g.worldPhase !== residue ||
		!g.effective?.scheduleConfirmed || g.effective.measuredWorldPhase !== residue)) return null;
	const takes = new Set(phase.groups.flatMap(g => g.takes));
	return row.takes >= 2 && takes.size === row.takes ? residue : null;
}

const exists = fs.existsSync;
const realRoot = fs.realpathSync(root);
function localPath(file) {
	const relative = path.relative(root, file);
	if (relative === ".." || relative.startsWith(".." + path.sep) || path.isAbsolute(relative)) throw new Error("Outside the ree checkout: " + file);
	let parent = file;
	while (!exists(parent)) parent = path.dirname(parent);
	const expected = path.join(realRoot, path.relative(root, parent));
	if (path.relative(expected, fs.realpathSync(parent))) throw new Error("Unexpected linked path inside FUZZ staging: " + parent);
	return file;
}
export const sceneId = s => hash(render(s));
const clockKeys = ["REE_PHYSICS_BIRTH_TICKS", "REE_PHYSICS_WORLD_PHASE"];
const runnerModules = fs.readdirSync(here).filter(name => name.endsWith(".mjs") && name !== "test.mjs").sort();
export const runnerVersion = hash([...runnerModules, "prelude.luau", "scene-cleanup.luau", "empty.rbxlx", "../parity/run.mjs", "fuzz/rank.mjs"]
	.map(name => fs.readFileSync(path.join(here, name), "utf8").replace(/\r\n/g, "\n")).join("\0"));

async function withLock(key, operation) {
	const id = hash(key).slice(0, 16);
	const socket = process.platform === "win32" ? "\\\\.\\pipe\\ree-physics-fuzz-" + id : path.join(os.tmpdir(), `ree-physics-fuzz-${id}.sock`);
	const lock = net.createServer(connection => connection.destroy());
	await new Promise((resolve, reject) => {
		lock.once("error", err => reject(err.code === "EADDRINUSE" ? new Error("Another physics fuzz runner is active") : err));
		lock.listen(socket, resolve);
	});
	try { return await operation(); }
	finally { await new Promise(resolve => lock.close(resolve)); }
}

export const oneSession = operation => withLock(os.homedir(), operation);

// Staging files belong to the checkout; scores and reduction checkpoints belong to the round.
// Only an operation that can start Studio needs the additional machine-wide session lock.
export function withRunLock(out, capture, operation) {
	const key = p => process.platform === "win32" ? p.toLowerCase() : p;
	return withLock("checkout:" + key(realRoot), () => withLock("round:" + key(fs.realpathSync(out)), () =>
		capture ? oneSession(operation) : operation()));
}

function call(args, options, allowRows = false) {
	const env = { ...process.env, REE_PHYSICS_QUEUE_WHO: "phys-fuzz", REE_PHYSICS_TRUTH_CACHE: options.raw,
		TEMP: options.tmp, TMP: options.tmp, TMPDIR: options.tmp };
	for (const key of clockKeys) delete env[key];
	Object.assign(env, options.clockInputs);
	const proc = spawnSync(process.execPath, ["tools/physics/run.mjs", ...args, "--ree", options.ree], {
		cwd: root, windowsHide: true, stdio: "inherit", env,
	});
	if (proc.error || proc.signal || (proc.status !== 0 && !(allowRows && proc.status === 1)))
		throw proc.error || new Error("Physics runner exited " + (proc.signal || proc.status));
	return proc.status;
}

// The canonical runner discovers files in the checkout. Expose one bounded batch there, then
// move both directories back into the local cache. Full traces and round history go to --out.
function staged(work) {
	const park = localPath(path.join(root, ".cache", "physics-fuzz-stage"));
	const marker = ".physics-fuzz-stage";
	const active = ["scenarios", "expected"].map(k => localPath(path.join(here, k, group)));
	const saved = ["scenarios", "expected"].map(k => localPath(path.join(park, k)));
	const own = p => exists(path.join(p, marker)) && fs.readFileSync(path.join(p, marker), "utf8") === group;
	fs.mkdirSync(park, { recursive: true });
	for (let i = 0; i < saved.length; i++) {
		for (const p of [saved[i], active[i]]) if (exists(p) && !own(p)) throw new Error("Existing directory belongs to another task: " + p);
		if (exists(active[i]) && exists(saved[i])) throw new Error("Both copies of FUZZ staging exist: " + active[i]);
	}
	try {
		for (let i = 0; i < saved.length; i++) {
			if (exists(active[i])) continue;
			if (!exists(saved[i])) {
				fs.mkdirSync(saved[i]); fs.writeFileSync(path.join(saved[i], marker), group, { flag: "wx" });
			}
			fs.mkdirSync(path.dirname(active[i]), { recursive: true });
			fs.renameSync(saved[i], active[i]);
		}
		return work(active[0], active[1]);
	} finally {
		for (let i = active.length - 1; i >= 0; i--) if (exists(active[i]) && own(active[i]) && !exists(saved[i])) fs.renameSync(active[i], saved[i]);
	}
}

export class Harness {
	constructor(out, ree, allowLegacy, raw, batch = 24) {
		this.out = path.resolve(out);
		this.ree = path.resolve(ree);
		this.raw = path.resolve(raw || path.join(this.out, "raw"));
		this.tmp = path.join(this.out, "tmp");
		this.batch = batch;
		this.allowLegacy = allowLegacy;
		this.clockInputs = Object.fromEntries(clockKeys.filter(key => process.env[key]?.trim()).map(key => [key, process.env[key].trim()]));
		const phase = Object.keys(this.clockInputs).length ? hash(JSON.stringify(this.clockInputs)) : "";
		this.campaign = phase ? path.join(this.out, "clock", phase) : this.out;
		this.cacheKey = hash(fs.readFileSync(this.ree)) + "-" + runnerVersion + (phase ? "-" + phase : "");
		this.dir = path.join(this.out, "scores", this.cacheKey);
		for (const p of [this.raw, this.tmp, this.dir, this.campaign, path.join(this.out, "inputs"), path.join(this.out, "fixtures")]) fs.mkdirSync(p, { recursive: true });
	}
	identify() {
		const file = path.join(this.dir, "engine.json");
		if (!exists(file)) {
			const scratch = path.join(this.dir, "identify.json");
			call(["seed/spinning-cube", "--json", scratch], this, true);
			const { engine, build, studio } = read(scratch);
			if (build !== this.cacheKey.split("-")[0]) throw new Error("Scored executable changed during identification");
			write(file, { engine, build, studio, preludeHash, runnerVersion,
				...(Object.keys(this.clockInputs).length ? { clockInputs: this.clockInputs } : {}) });
		}
		const info = read(file);
		if (info.engine !== "physics on" && !this.allowLegacy) throw new Error("Selected build has no physics switch. Select a solver build or use --allow-legacy for a pilot.");
		this.info = info;
		return info;
	}
	measure(scenes, recordedOnly = false) {
		return this.measureSources(scenes.map(render), recordedOnly);
	}
	measureSources(sources, recordedOnly = false) {
		if (!this.info) this.identify();
		const wanted = new Map(sources.map(source => [hash(source), source]));
		const pending = [...wanted.keys()].filter(id => !exists(path.join(this.dir, id + ".json")));
		const errors = new Map();
		for (let start = 0; start < pending.length; start += this.batch) {
			const ids = pending.slice(start, start + this.batch);
			staged((sourceDir, truthDir) => {
				const names = ids.map((_, i) => "case-" + String(i).padStart(3, "0"));
				for (const [i, id] of ids.entries()) {
					const source = wanted.get(id);
					atomic(path.join(sourceDir, names[i] + ".luau"), source);
					atomic(path.join(this.out, "inputs", id + ".luau"), source);
					const archived = path.join(this.out, "fixtures", id + ".json");
					if (exists(archived)) fs.copyFileSync(archived, path.join(truthDir, names[i] + ".json"));
				}
				const selected = names.map(name => group + "/" + name);
				const missing = recordedOnly ? [] : scenariosDirect(selected).filter(s => {
					if (!exists(path.join(this.out, "fixtures", s.hash + ".json"))) return true;
					try { return readTruth(s, true).takes.length < 2; }
					catch { return true; }
				}).map(s => s.name);
				const code = missing.length ? call(["capture", ...missing, "--birth-witness", "--takes", "2", "--workers", "1", "--pending"], this, true) : 0;
				const reportFile = path.join(this.dir, "batch-" + randomUUID() + ".json");
				call([...selected, "--json", reportFile], this, true);
				const report = read(reportFile);
				if (report.engine !== this.info.engine || report.build !== this.info.build) throw new Error("Engine changed during round");
				const lookup = new Map(report.rows.map(row => [row.name, row]));
				let accepted = 0;
				for (const [i, id] of ids.entries()) {
					const row = lookup.get(selected[i]);
					if (!row) throw new Error("Missing runner row for " + selected[i]);
					// A clock or engine error can leave two valid native takes available for replay.
					if (row.takes >= 2) {
						const fixture = path.join(truthDir, names[i] + ".json");
						const meta = read(fixture);
						if (meta.scenarioHash !== id || meta.preludeHash !== preludeHash) throw new Error("Fixture belongs to another source");
						fs.copyFileSync(fixture, path.join(this.out, "fixtures", id + ".json"));
					} else if (row.status !== "error") throw new Error("Cannot rank a single Roblox take");
					if (row.status === "error") { errors.set(id, row); continue; }
					write(path.join(this.dir, id + ".json"), row);
					accepted++;
				}
				// Stop a reduction campaign if Studio is unavailable; saved successful batches remain reusable.
				if (!accepted && code && [...errors.values()].every(r => /^(missing|stale) truth/.test(r.error ?? "")))
					throw new Error("Capture supplied no accepted pairs in this batch. See the capture diagnostics and retry the same round.");
			});
		}
		return sources.map(source => {
			const id = hash(source);
			return errors.get(id) ?? read(path.join(this.dir, id + ".json"));
		});
	}
	scoreNamed(names, file, raw = this.raw) {
		this.identify();
		if (!names.length || !names.every(name => /^fuzz\/[a-z0-9-]+$/.test(name))) throw new Error("Choose named FUZZ regressions");
		const result = path.join(this.dir, file + "-" + randomUUID() + ".json");
		call([...names, "--json", result], { ...this, raw }, true);
		const report = read(result);
		if (report.engine !== this.info.engine || report.build !== this.info.build) throw new Error("Score used a different executable");
		return report;
	}
	publish(entries) {
		if (!entries.length) return [];
		this.identify();
		const selected = [];
		const batches = new Map();
		const previous = new Map();
		for (const e of entries) {
			if (!/^[a-z0-9-]+$/.test(e.name)) throw new Error("Invalid regression name");
			const name = "fuzz/" + e.name;
			const file = localPath(path.join(here, "scenarios", name + ".luau")), source = render(e.scene);
			if (exists(file) && fs.readFileSync(file, "utf8").replace(/\r\n/g, "\n") !== source) throw new Error("Conflicting regression name " + name);
			const fixture = localPath(path.join(here, "expected", name + ".json"));
			for (const f of [file, fixture]) previous.set(f, exists(f) ? fs.readFileSync(f) : null);
			selected.push(name);
			const residue = observedCreationResidue(e.row, e.target.side);
			// A server-only batch can target the server's own clock directly.
			const key = residue == null ? "" : e.scene.context + "/" + residue;
			if (!batches.has(key)) batches.set(key, { residue, names: [] });
			batches.get(key).names.push(name);
		}
		const restored = new Set();
		let quarantine;
		const restore = file => {
			if (restored.has(file)) return;
			if (exists(file)) {
				if (!quarantine) {
					const park = localPath(path.join(root, ".cache", "physics-fuzz-stage"));
					fs.mkdirSync(park, { recursive: true });
					quarantine = fs.mkdtempSync(path.join(park, "unconfirmed-"));
				}
				fs.renameSync(file, path.join(quarantine, path.basename(file)));
			}
			const content = previous.get(file);
			if (content !== null) atomic(file, content);
			restored.add(file);
		};
		try {
			for (const [i, e] of entries.entries()) atomic(path.join(here, "scenarios", selected[i] + ".luau"), render(e.scene));
			// Fresh paired takes check that the reduction still reproduces apart from its search data.
			// A new cache also prevents the harness from resuming individual takes from the reduction.
			const fresh = path.join(this.out, "confirmations", randomUUID());
			fs.mkdirSync(fresh, { recursive: true });
			for (const { residue, names } of batches.values()) {
				const clock = residue == null ? [] : ["--creation-residue", String(residue)];
				call(["capture", ...names, "--birth-witness", ...clock, "--takes", "2", "--workers", "1"], { ...this, raw: fresh }, true);
			}
			const report = this.scoreNamed(selected, "regressions", fresh);
			const confirmed = [], rejected = [];
			for (const [i, c] of entries.entries()) {
				const row = report.rows.find(r => r.name === selected[i]);
				const captured = path.join(fresh, this.info.studio, sceneId(c.scene), preludeHash);
				const paired = exists(captured) && fs.readdirSync(captured, { withFileTypes: true }).some(d => {
					const receipt = path.join(captured, d.name, "complete.json");
					return d.isDirectory() && exists(receipt) && read(receipt).count >= 2;
				});
				const fixture = path.join(here, "expected", selected[i] + ".json");
				const requested = observedCreationResidue(c.row, c.target.side);
				const phaseMatches = requested == null || observedCreationResidue(row, c.target.side) === requested;
				const measured = paired && row?.takes >= 2 && row.status !== "error" && exists(fixture) && phaseMatches;
				if (measured && reproduces(row, c.target)) { confirmed.push(row); continue; }
				const measurement = measured ? { row, source: sceneId(c.scene), fixture: fixtureHashes(fs.readFileSync(fixture, "utf8"))[0], cache: fresh } : null;
				restore(path.join(here, "scenarios", selected[i] + ".luau"));
				restore(fixture);
				rejected.push({ name: selected[i], reason: measured ? "fresh pair fell below the signed witness cutoff" :
					row?.error ?? (paired && !phaseMatches ? "creation phase of the fresh pair is unverified" : "no fresh pair"), measurement });
			}
			return { ...report, rows: confirmed, rejected, confirmationCache: fresh };
		} catch (error) {
			for (const file of previous.keys()) restore(file);
			throw error;
		}
	}
}
