import { limbNames, render } from "./render.mjs";
import { reproduces } from "./rank.mjs";
import { sceneId } from "./harness.mjs";

const copy = structuredClone;
function withoutParts(s, ids) {
	const dropped = new Set(ids);
	s.parts = s.parts.filter(p => !dropped.has(p.id));
	s.links = s.links.filter(l => !dropped.has(l.a) && !dropped.has(l.b));
	if (dropped.has("body") || dropped.has("floor")) delete s.groups;
}

function simplifyPart(p) {
	p.shape = "Block"; p.size = [1, 1, 1]; p.angles = [0, 0, 0];
	delete p.material; delete p.physical; delete p.velocity; delete p.spin;
}

function chunks(values) {
	if (!values.length) return [];
	const result = [values];
	for (let n = 2; n < values.length * 2; n *= 2) {
		const width = Math.ceil(values.length / n);
		for (let i = 0; i < values.length; i += width) result.push(values.slice(i, i + width));
		if (width === 1) break;
	}
	return result;
}

function simplerNumber(value, positive = false) {
	const candidates = positive ? [1] : [0, Math.sign(value)];
	if (Math.abs(value) > 1) {
		candidates.push(Math.trunc(value));
		const n = Math.trunc(Math.abs(value)), sign = Math.sign(value);
		for (let gap = Math.ceil(n / 2); gap >= 1; gap = Math.floor(gap / 2)) candidates.push(sign * (n - gap));
	}
	return [...new Set(candidates)].filter(x => x !== value && (positive ? x >= 0.2 && (x === 1 || Math.abs(x - 1) < Math.abs(value - 1)) : Math.abs(x) < Math.abs(value)));
}

function* simplerVector(v) {
	yield v.map(() => 0);
	for (const [j, value] of v.entries()) for (const n of simplerNumber(value)) {
		const next = [...v]; next[j] = n; yield next;
	}
}

export function* reductions(scene, target) {
	const seen = new Set([render(scene)]);
	function* change(apply) {
		const next = copy(scene);
		apply(next);
		if (!next.walker && !next.parts.some(p => p.trace)) return;
		if (target.label === "hit" && (!next.blast || next.blast.at > next.frames)) return;
		if (["touch", "end-touch"].includes(target.label) && !next.parts.some(p => p.watch && p.touch)) return;
		if (["humanoid", "state"].includes(target.label) && !next.walker) return;
		if (target.field?.startsWith("sample ") && !(next.walker && target.label === "body") &&
			!next.parts.some(p => p.id === target.label && p.trace)) return;
		const text = render(next);
		if (seen.has(text)) return;
		seen.add(text);
		yield next;
	}
	// Try large reductions first. If one fails, later candidates remove the same dimensions independently.
	const mainIds = new Set(["body", target.label]);
	const primary = scene.links.find(l => l.className === scene.kind);
	if (primary?.b) mainIds.add(primary.b);
	if (scene.parts.some(p => p.id === "floor")) mainIds.add("floor");
	const extra = scene.parts.filter(p => !mainIds.has(p.id)).map(p => p.id);
	const uncomplicated = s => {
		delete s.motionNotes;
		withoutParts(s, extra);
		s.links = s.links.filter(l => l.className === scene.kind);
		for (const p of s.parts) {
			if (p.anchored) { delete p.physical; delete p.material; }
			else simplifyPart(p);
		}
	};
	// Try default attachments, short offsets and one frame together before measuring single-field edits.
	yield* change(s => {
		uncomplicated(s);
		s.frames = 1; s.gravity = 0;
		for (const p of s.parts) {
			if (p.anchored) simplifyPart(p);
			p.pos = p.pos.map(n => Math.sign(n) * Math.min(1, Math.abs(n)));
		}
		for (const l of s.links) { l.props = {}; delete l.angles; delete l.offset; delete l.switch; }
	});
	yield* change(s => { uncomplicated(s); s.frames = 1; });
	yield* change(uncomplicated);
	if (scene.motionNotes) yield* change(s => { delete s.motionNotes; });
	for (const frames of new Set([1, 2, Math.floor(scene.frames / 2), scene.frames - 1])) {
		if (frames >= 1 && frames < scene.frames) yield* change(s => { s.frames = frames; });
	}
	for (const ids of chunks(scene.parts.map(p => p.id))) yield* change(s => withoutParts(s, ids));
	for (const ids of chunks(scene.links.map((_, i) => i))) yield* change(s => { s.links = s.links.filter((_, i) => !ids.includes(i)); });
	for (const key of ["groups", "blast", "walker"]) if (scene[key]) yield* change(s => { delete s[key]; });
	for (const gravity of simplerNumber(scene.gravity)) yield* change(s => { s.gravity = gravity; });
	for (const [i, p] of scene.parts.entries()) {
		yield* change(s => simplifyPart(s.parts[i]));
		if (p.shape !== "Block") yield* change(s => { s.parts[i].shape = "Block"; });
		for (const property of ["velocity", "spin", "physical", "material", "watch"]) {
			if (p[property]) yield* change(s => { delete s.parts[i][property]; });
		}
		for (const property of ["anchored", "trace"]) {
			if (p[property]) yield* change(s => { s.parts[i][property] = false; });
		}
		for (const property of ["collide", "touch"]) {
			if (!p[property]) yield* change(s => { s.parts[i][property] = true; });
		}
		for (const key of ["pos", "size", "angles", "velocity", "spin", "physical"]) {
			if (!p[key]) continue;
			const isSize = key === "size";
			const neutral = isSize ? (p.shape === "Truss" ? 2 : 1) : 0;
			const update = (s, indexes, v) => {
				for (const j of indexes) s.parts[i][key][j] = v;
			};
			if (key !== "physical") yield* change(s => { s.parts[i][key] = p[key].map(() => neutral); });
			const axes = isSize && p.shape === "Ball" ? [[0, 1, 2]] : isSize && p.shape === "Cylinder" ? [[0], [1, 2]]
				: isSize && p.shape === "Truss" ? [[1]] : p[key].map((_, j) => [j]);
			for (const indices of axes) {
				const j = indices[0];
				for (const v of simplerNumber(p[key][j], isSize || (key === "physical" && j === 0))) {
					if (isSize && p.shape === "Truss" && (v < 2 || v % 2 !== 0)) continue;
					yield* change(s => update(s, indices, v));
				}
			}
		}
	}
	for (const [i, l] of scene.links.entries()) {
		for (const keys of chunks(Object.keys(l.props))) yield* change(s => { for (const k of keys) delete s.links[i].props[k]; });
		if (l.switch) {
			yield* change(s => { delete s.links[i].switch; });
			for (const v of simplerNumber(l.switch.frame)) yield* change(s => { s.links[i].switch.frame = v; });
		}
		for (const k of ["angles", "offset"]) if (l[k]) {
			yield* change(s => { delete s.links[i][k]; });
			for (const v of simplerVector(l[k])) yield* change(s => { s.links[i][k] = v; });
		}
		for (const [k, x] of Object.entries(l.props)) {
			if (typeof x === "boolean" && x) yield* change(s => { s.links[i].props[k] = false; });
			if (typeof x === "number") for (const v of simplerNumber(x)) yield* change(s => { s.links[i].props[k] = v; });
			if (Array.isArray(x)) for (const v of simplerVector(x)) yield* change(s => { s.links[i].props[k] = v; });
			if (x?.angles) for (const v of simplerVector(x.angles)) yield* change(s => { s.links[i].props[k] = { angles: v }; });
		}
	}
	if (scene.walker) {
		const limbs = scene.walker.limbs ?? limbNames;
		for (const omit of chunks(limbs)) yield* change(s => { s.walker.limbs = limbs.filter(name => !omit.includes(name)); });
		if (scene.walker.move) yield* change(s => { delete s.walker.move; });
		for (const k of ["position", "move"]) if (scene.walker[k]) {
			for (const v of simplerVector(scene.walker[k])) yield* change(s => { s.walker[k] = v; });
		}
		for (const key of ["speed", "power", "jump", "start"]) {
			for (const v of simplerNumber(scene.walker[key])) yield* change(s => { s.walker[key] = v; });
		}
	}
	if (scene.blast) for (const key of ["radius", "pressure", "jointRadius", "at"]) {
		for (const v of simplerNumber(scene.blast[key])) yield* change(s => { s.blast[key] = v; });
	}
	if (scene.blast) for (const v of simplerVector(scene.blast.position)) yield* change(s => { s.blast.position = v; });
	// Contact and state changes can disappear for several frames and recur. An earlier valid
	// prefix need not be reachable by decrementing the duration one frame at a time.
	for (let f = 3; f < scene.frames - 1; f++) yield* change(s => { s.frames = f; });
}

// A round shares one capture batch among unrelated seeds. Each decision uses fresh paired truth
// for that exact script or an earlier measurement of the identical bytes and engine.
function* candidates(c) {
	for (const next of reductions(c.scene, c.target)) {
		if (!c.rejectedSources?.[sceneId(next)]) yield next;
	}
}

export async function minimize(cases, measure, save, width = 24) {
	let active = cases.filter(c => !c.done && !c.unstableOriginal).map(c => ({ c, iter: candidates(c), unknown: false }));
	while (active.length) {
		const requests = [];
		const { creationResidue, target } = active[0].c;
		const phase = creationResidue == null ? null : { side: target.side, residue: creationResidue };
		// Fill the shared session with edits that can use the same role's creation clock.
		const batch = active.filter(({ c }) => phase ? c.creationResidue === phase.residue && c.target.side === phase.side : c.creationResidue == null).slice(0, width);
		const queue = [...batch];
		for (let i = 0; i < queue.length && requests.length < width; i++) {
			const job = queue[i], next = job.iter.next();
			if (next.done) { job.exhausted = true; continue; }
			requests.push({ job, scene: next.value });
			queue.push(job);
		}
		const measured = requests.length ? await measure(requests.map(r => r.scene), phase) : [];
		if (measured.length !== requests.length) throw new Error("Reduction batch lost a result");
		const accepted = new Set();
		for (const [i, { job, scene }] of requests.entries()) {
			if (accepted.has(job)) continue;
			const r = measured[i];
			job.c.trials++;
			if (r.status === "error") { job.unknown = true; continue; }
			if (!reproduces(r, job.c.target)) continue;
			job.c.scene = scene; job.c.steps++; job.c.row = r;
			job.iter = candidates(job.c);
			job.exhausted = false; job.unknown = false;
			accepted.add(job);
		}
		for (const job of batch) if (job.exhausted) {
			job.c.done = !job.unknown;
			job.c.pending = job.unknown ? "unmeasured reduction" : null;
		}
		const served = new Set(batch);
		active = active.filter(job => !served.has(job)).concat(batch.filter(job => !job.exhausted));
		await save(cases);
	}
	return cases;
}
