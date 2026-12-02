import { mechanisms, endpoints, settings } from "./mechanisms.mjs";

export const shapes = ["Ball", "Block", "Cylinder", "Wedge", "CornerWedge", "Truss"];
const materials = ["Plastic", "SmoothPlastic", "Metal", "Wood", "Rubber", "Concrete", "Ice", "Glass"];
export const zero = [0, 0, 0];

function random(seed) {
	let state = seed >>> 0;
	return {
		int(n) {
			state = (state + 0x6d2b79f5) >>> 0;
			let t = Math.imul(state ^ state >>> 15, state | 1);
			t ^= t + Math.imul(t ^ t >>> 7, t | 61);
			return Math.floor(((t ^ t >>> 14) >>> 0) * n / 4294967296);
		},
		pick(xs) { return xs[this.int(xs.length)]; },
	};
}

export function deck(weights = {}) {
	const extra = [];
	for (const [k, n] of Object.entries(weights)) {
		if (!mechanisms.includes(k) || !Number.isInteger(n) || n < 0 || n > 4) throw new Error("Invalid mechanism weight for " + k);
	}
	for (const k of mechanisms) for (let i = 0; i < (weights[k] ?? 0); i++) extra.push(k);
	return [...mechanisms, ...extra];
}

export function generate(seed, weights = {}, version = 2) {
	if (![1, 2].includes(version)) throw new Error("Unknown physics fuzz recipe version " + version);
	if (!Number.isInteger(seed) || seed < 0 || seed > 0xffffffff) throw new Error("seed must be an unsigned 32-bit integer");
	const schedule = deck(weights);
	const kind = schedule[seed % schedule.length];
	const rng = random(seed);
	const pick = (...xs) => rng.pick(xs);
	const v = (xs) => [rng.pick(xs), rng.pick(xs), rng.pick(xs)];
	const moving = () => v([-8, -2, 0, 0, 0.5, 4, 12]);
	const angles = () => v([-45, -15, 0, 0, 5, 30, 90]);
	const ground = ["drop", "ramp", "stack", "pile", "filter", "touch", "walk", "jump", "NoCollisionConstraint"].includes(kind);
	const scene = { seed, kind, frames: pick(12, 18, 30, 42, 54), context: ground || kind === "explosion" || rng.int(3) === 0 ? "server" : "client",
		gravity: ground || kind === "flight" ? pick(24, 96, 196.2, 260) : pick(0, 0, 0, 12),
		chaotic: kind === "stack" || kind === "pile", parts: [], links: [] };
	function part(id, pos, options = {}) {
		const shape = options.shape ?? rng.pick(shapes);
		const dims = rng.int(7) ? [0.2, 0.5, 1, 1.5, 2, 3, 5] : [0.2, 0.25, 4, 16, 40, 100, 200];
		const size = options.size ?? v(dims);
		if (shape === "Ball") size.fill(size[0]);
		if (shape === "Cylinder") size[2] = size[1];
		if (shape === "Truss") size.splice(0, 3, 2, Math.max(2, 2 * Math.round(size[1] / 2)), 2);
		const p = { id, pos, shape, size, angles: angles(), collide: ground, touch: true,
			material: rng.pick(materials), ...options };
		if (rng.int(3) === 0) p.physical = [pick(0.1, 0.7, 1, 5), pick(0, 0.125, 0.5, 1.2), pick(0, 0.25, 0.8, 1), pick(0, 1, 50, 100), pick(0, 1, 50, 100)];
		scene.parts.push(p);
		return p;
	}
	function link(className, body, other) {
		const uses = endpoints(className);
		const l = { className, a: body.id, props: settings(className, rng, body.pos) };
		if (!["body", "single"].includes(uses) && other) l.b = other.id;
		if (uses === "pair" || uses === "single") {
			l.offset = v([-0.5, 0, 0, 0.5]);
			l.angles = angles();
		}
		// Timed edits use a separate stream so changing their frequency preserves the rest of the scene.
		const edits = random(seed ^ Math.imul(scene.links.length + 1, 0x85ebca6b));
		if (!["body", "target"].includes(uses) && edits.int(4) === 0) {
			l.props.Enabled = edits.int(2) === 0;
			l.switch = { frame: 1 + edits.int(Math.min(12, scene.frames)), enabled: !l.props.Enabled };
		}
		scene.links.push(l);
	}
	if (ground) {
		const slope = kind === "ramp" ? pick(-30, -10, 5, 20, 45) : 0;
		part("floor", [0, -0.5, 0], { shape: "Block", size: [40, 1, 40], angles: [0, 0, slope], anchored: true, collide: true });
	}
	if (kind === "walk" || kind === "jump") {
		scene.walker = { position: [pick(-4, 0, 2), 3.1, 0], speed: pick(4, 8, 16, 24), power: pick(12, 32, 50, 66),
			move: [pick(-1, 0.5, 1), 0, pick(-1, 0, 1)], start: pick(1, 2, 4), jump: kind === "jump" ? pick(6, 8, 10) : 0 };
		scene.frames = Math.max(scene.frames, 24);
	} else {
		const position = ground ? [0, pick(0.5, 1, 2, 4, 6), 0] : [0, pick(12, 16, 20), 0];
		const body = part("body", position, { trace: true });
		if (ground || kind === "flight" || rng.int(3) === 0) body.velocity = moving();
		if (kind === "flight" || rng.int(3) === 0) body.spin = moving();
		if (kind === "filter" || kind === "touch") {
			body.watch = true;
			body.touch = true;
			body.collide = pick(true, true, false);
			const floor = scene.parts[0];
			floor.touch = pick(true, true, false);
			body.velocity = [0, -pick(4, 12, 30), 0];
			if (kind === "filter") scene.groups = { collide: pick(true, false) };
		} else if (kind === "explosion") {
			scene.blast = { at: pick(1, 2, 4), position: [-2, position[1], 0], radius: pick(4, 8, 16), pressure: pick(100, 500, 3000),
				jointRadius: pick(0, 0.5, 1) };
		} else if (kind === "stack" || kind === "pile") {
			const number = kind === "stack" ? pick(3, 5, 10) : pick(6, 14, 32, 56);
			body.pos = [0, 1, 0]; body.shape = "Block"; body.size = [2, 2, 2]; body.angles = [...zero];
			for (let i = 1; i < number; i++) {
				const pos = kind === "stack" ? [pick(-0.2, 0, 0.2), 1 + 2 * i, 0] : [rng.int(9) - 4, 2 + rng.int(15), rng.int(9) - 4];
				part("p" + i, pos, { size: [2, 2, 2], ...(kind === "stack" ? { shape: "Block" } : {}), trace: i === number - 1 });
			}
		} else if (!["flight", "drop", "ramp"].includes(kind)) {
			let other;
			if (!["body", "single"].includes(endpoints(kind))) {
				other = kind === "NoCollisionConstraint" ? scene.parts[0] : part("pivot",
					[position[0] + pick(1, 2, 4), position[1] + pick(0, 1), position[2] + pick(0, 1)],
					{ shape: "Block", size: [1, 1, 1], anchored: kind !== "WeldConstraint" && kind !== "RigidConstraint" && rng.int(4) !== 0, collide: false });
				if (kind === "WeldConstraint" || kind === "RigidConstraint") { body.spin = moving(); body.velocity = moving(); }
			}
			link(kind, body, other);
		}
		// Interactions share a body: a second force or an offset welded mass can change the primary mechanism's response.
		if (rng.int(4) === 0) {
			const ballast = part("ballast", [position[0] + 2, position[1] + 0.5, position[2]], { size: [1, 1, 1], collide: pick(true, false) });
			link("WeldConstraint", body, ballast);
		}
		if (rng.int(6) === 0) link(pick("VectorForce", "BodyThrust", "Torque"), body);
	}
	// Interleave very short single-mechanism scenes with mixed scenes. A first-step discrepancy
	// is useful even when a longer drop or a second actuator would swamp it.
	if (Math.floor(seed / schedule.length) % 4 === 1 && !scene.walker && !scene.chaotic) {
		scene.parts = scene.parts.filter(p => p.id !== "ballast");
		scene.links = scene.links.filter(l => l.className === kind && l.b !== "ballast");
		scene.frames = pick(1, 2, 4, 8);
		if (!ground && kind !== "flight") scene.gravity = 0;
		for (const p of scene.parts) {
			p.shape = "Block"; p.angles = [...zero]; p.material = "Plastic";
			delete p.physical;
			if (p.id === "floor") { p.size = [4, 1, 4]; continue; }
			p.size = [1, 1, 1];
			const height = ground ? 0.45 : 0;
			p.pos = [p.id === "pivot" ? 2 : 0, height, 0];
			if (kind !== "flight" && kind !== "touch" && kind !== "filter") { delete p.velocity; delete p.spin; }
		}
		for (const l of scene.links) { delete l.angles; delete l.offset; delete l.switch; delete l.props.Enabled; }
		if (scene.blast) { scene.blast.at = 1; scene.blast.position = [-1, 0, 0]; }
	}
	if (version === 1) scene.motionNotes = true;
	return scene;
}
