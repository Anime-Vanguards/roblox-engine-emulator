import { mechanisms, ownerOf } from "./mechanisms.mjs";

const axes = ["px", "py", "pz", "vx", "vy", "vz", "wx", "wy", "wz"];
const unitOf = { position: "studs", linear: "studs/s", angular: "rad/s", rotation: "deg" };
const coreContacts = new Set(["Ball/Ball", "Ball/Block", "Block/Ball"]);
const motionUnit = axis => axis[0] === "p" ? "studs" : axis[0] === "v" ? "studs/s" : "rad/s";
const ulp = x => Math.max(2 ** -149, 2 ** (Math.floor(Math.log2(Math.abs(x))) - 23));

function excursion(actual, roblox) {
	if (!Number.isFinite(actual) || !roblox.length || !roblox.every(Number.isFinite)) return null;
	const lo = Math.min(...roblox), hi = Math.max(...roblox);
	const direction = actual < lo ? -1 : 1;
	const edge = direction < 0 ? lo : hi;
	const excess = direction * (actual - edge);
	if (excess <= Math.max(ulp(actual), ulp(edge))) return null;
	return { actual, roblox, direction, excess, severity: excess / Math.max(1, hi - lo) };
}

function quaternionAngle(left, right) {
	const l = Math.hypot(...left), r = Math.hypot(...right);
	const sign = left.reduce((n, x, i) => n + x * right[i], 0) < 0 ? -1 : 1;
	const chord = Math.hypot(...left.map((x, i) => x / l - sign * right[i] / r));
	return 4 * Math.asin(Math.min(1, chord / 2)) * 180 / Math.PI;
}

export function evidence(row) {
	if (row.status !== "diverged" || row.takes < 2) return [];
	const results = new Map();
	const put = (side, label, field, unit, frame, measurement, detail = "") => {
		if (!measurement) return;
		const key = JSON.stringify([side, label, field, detail, measurement.direction]);
		if ((results.get(key)?.excess ?? -1) >= measurement.excess) return;
		results.set(key, { key, side, label, field, unit, frame, detail, ...measurement });
	};
	for (const [side, score] of Object.entries(row.sides)) {
		const previousFindings = results.size;
		const distribution = score.outcomeDistribution;
		const nativeClass = distribution?.classes.find(c => c.label === distribution.rEngineClass);
		const classTakes = nativeClass && nativeClass.takes.length < row.takes ? nativeClass.takes : null;
		const referenceValues = (refs, selected) => selected ? selected.map(n => refs[n - 1]) : refs;
		const comparison = selected => selected ? { comparedTakes: selected, outcomeClass: nativeClass.label } : {};
		const add = (label, field, unit, frame, actual, refs, detail, selected) => {
			const m = excursion(actual, referenceValues(refs, selected));
			if (m) put(side, label, field, unit, frame, { ...m, roblox: refs, ...comparison(selected) }, detail);
		};
		const category = (label, field, frame, actual, refs, selected) => {
			const values = referenceValues(refs, selected);
			if (!values.includes(actual)) put(side, label, field, "category", frame,
				{ actual, roblox: refs, direction: 0, excess: 1, severity: 1, ...comparison(selected) }, JSON.stringify([actual, [...new Set(values)].sort()]));
		};
		if (distribution?.classes.length > 1 && !nativeClass) {
			const refs = Array.from({ length: row.takes }, (_, i) => distribution.classes.find(c => c.takes.includes(i + 1)).label);
			category(distribution.trigger.label, "observed outcome", row.frames, "unobserved", refs);
		}
		// Totals in the standard summary are aligned to take 1. Both takes can legitimately have different counts.
		for (const event of score.eventDetails) {
			const count = event.offsets.length + event.extra.length;
			const frames = [...event.missing, ...event.extra];
			add(event.label, "event count", "events", frames.length ? Math.min(...frames) : row.frames,
				count, event.roblox.map(list => list.length), event.value);
		}
		for (const n of score.notes) {
			if (!n.label.endsWith(".motion") || !n.roblox.every(v => typeof v === "string")) continue;
			// Older reports only expose per-frame component values through the sampled notes.
			if (score.items[n.label.slice(0, -7)]?.componentExcess) continue;
			const observed = n.rEngine.split(" ").map(Number), refs = n.roblox.map(v => v.split(" ").map(Number));
			if (observed.length !== axes.length || refs.some(r => r.length !== axes.length)) continue;
			for (const [i, axis] of axes.entries()) add(n.label.slice(0, -7), "sample " + axis, motionUnit(axis), n.frame, observed[i], refs.map(r => r[i]));
		}
		for (const [label, item] of Object.entries(score.items)) {
			if (!item.outcome) for (const [axis, peak] of Object.entries(item.componentExcess ?? {})) {
				const { frame, rEngine, roblox, excess } = peak;
				put(side, label, "sample " + axis, motionUnit(axis), frame, {
					actual: rEngine, roblox, direction: Math.sign(excess), excess: Math.abs(excess),
					severity: Math.abs(excess) / Math.max(1, Math.max(...roblox) - Math.min(...roblox)),
				});
			}
			if (item.outcome) {
				const { rEngine, roblox } = item.outcome;
				for (const field of new Set([rEngine, ...roblox].flatMap(Object.keys))) {
					const actual = rEngine[field] ?? null, refs = roblox.map(r => r[field] ?? null);
					if (Number.isFinite(actual) && refs.every(Number.isFinite)) {
						const unit = field === "settled" ? "frames" : field.startsWith("meanSpeed") ? "studs²/s²" : "studs";
						add(label, field, unit, row.frames, actual, refs, undefined, classTakes);
					} else category(label, field, row.frames, actual, refs, classTakes);
				}
			} else if (item.firstFrame !== null && item.kind === "f") {
				// For two takes, max trajectory distance minus max take distance is a conservative lower bound.
				// These maxima need not occur at the same frame. Keep that distinction in the evidence.
				for (const [q, unit] of Object.entries(unitOf)) if (row.takes === 2) {
					if (q === "rotation" && item.max[q] - item.spread[q] <= 2 ** -23 * 2 * 180 / Math.PI) continue;
					if (q !== "rotation" && row.tags?.includes("fuzz")) continue;
					add(label, "trajectory " + q + " lower bound", unit, null, item.max[q], [0, item.spread[q]]);
				}
			}
		}
		const first = score.first;
		if (!first) continue;
		if (first.field === "pose and velocities" && Array.isArray(first.rEngine) && first.roblox.every(Array.isArray)) {
			for (const axis of first.outside ?? []) {
				if (axis === "rotation") {
					const qs = first.roblox.map(r => r.slice(3, 7)), rotation = first.rEngine.slice(3, 7);
					const distances = qs.map(q => quaternionAngle(rotation, q));
					const worst = Math.max(...distances), anchor = distances.indexOf(worst);
					const m = excursion(worst, qs.map(q => quaternionAngle(q, qs[anchor])));
					if (m) put(side, first.label, "first rotation", "deg", first.frame, { ...m, referenceTake: anchor + 1 });
				} else if (axes.includes(axis)) {
					const i = axes.indexOf(axis), index = i < 3 ? i : i + 4;
					add(first.label, "first " + axis, motionUnit(axis), first.frame, first.rEngine[index], first.roblox.map(r => r[index]));
				}
			}
		} else if (first.field === "humanoid" && Array.isArray(first.rEngine) && first.roblox.every(Array.isArray)) {
			for (const f of first.outside ?? []) {
				const i = ["state", "floor", "moveX", "moveY", "moveZ", "jump"].indexOf(f);
				if (i < 0) continue;
				const values = first.roblox.map(r => r[i]);
				if (Number.isFinite(first.rEngine[i])) add(first.label, f, "direction", first.frame, first.rEngine[i], values);
				else category(first.label, f, first.frame, first.rEngine[i], values);
			}
		} else if (first.field === "event frame") {
			add(first.label, first.field, "frames", first.frame, first.rEngine, first.roblox.filter(Number.isFinite));
		}
		if (results.size === previousFindings) {
			// The harness itself classified this categorical/presence/payload result. Retain the identity of its evidence.
			const detail = (first.outside ?? []).join(",");
			put(side, first.label, first.field, "observation", first.frame,
				{ actual: first.rEngine, roblox: first.roblox, direction: 0, excess: 1, severity: 0 }, detail);
		}
	}
	return [...results.values()].sort((a, b) => b.severity - a.severity || a.key.localeCompare(b.key, "en"));
}

export function rank(rows) {
	return rows.map(row => {
		const findings = evidence(row);
		const event = findings.filter(f => f.unit === "events");
		const missing = event.filter(f => f.direction < 0).reduce((n, f) => n + f.excess, 0);
		const extra = event.filter(f => f.direction > 0).reduce((n, f) => n + f.excess, 0);
		return { name: row.name, status: row.status, takes: row.takes ?? 0, error: row.error, findings,
			severity: findings[0]?.severity ?? 0, missing, extra };
	}).sort((a, b) => b.severity - a.severity || b.missing + b.extra - a.missing - a.extra || a.name.localeCompare(b.name, "en"));
}

export function goalFor(row) {
	// Prefer a signed, observable witness over an unsigned conservative bound when minimizing a case.
	const findings = evidence(row);
	return findings.find(f => f.unit === "events") ?? findings.find(f => !f.field.endsWith("lower bound") && !f.field.startsWith("first ")) ??
		findings.find(f => !f.field.endsWith("lower bound")) ?? findings[0];
}

export function reproduces(row, target) {
	if (!target) return false;
	const observed = evidence(row).find(f => f.key === target.key);
	// A catastrophic error should never minimize to a last-bit discrepancy on the same axis.
	return !!observed && observed.excess >= Math.min(target.excess, Math.max(0.000001, Math.min(1, target.excess / 10)));
}

export function owner(scene, finding) {
	if (scene.walker) return "HUMANOID";
	if (finding.label === "hit" || finding.label === "touch" || finding.label === "end-touch" || scene.groups || scene.blast) return "EVENTS";
	const primary = scene.links.find(l => l.className === scene.kind) ?? scene.links[0];
	if (primary) return ownerOf[primary.className];
	const colliders = scene.parts.filter(p => p.collide);
	// CORE owns sphere/sphere and sphere/box. COLLIDE supplies box/box and the other primitive pairs.
	const otherPair = colliders.some((p, i) => colliders.slice(i + 1).some(q =>
		!(p.anchored && q.anchored) && !coreContacts.has(p.shape + "/" + q.shape)));
	return otherPair ? "COLLIDE" : "CORE";
}

export function mechanismOf(s) {
	if (s.walker) return s.walker.jump && s.walker.jump <= s.frames ? "jump" : "walk";
	if (s.blast) return "explosion";
	if (s.groups) return "filter";
	const primary = s.links.find(l => l.className === s.kind) ?? s.links[0];
	if (primary) return primary.className;
	if (s.parts.some(p => p.watch && p.touch)) return "touch";
	const moving = s.parts.find(p => p.trace && !p.anchored) ?? s.parts.find(p => p.trace);
	if (s.parts.filter(p => p.collide).length < 2) return (moving?.shape ?? "body") + "-flight";
	if (s.chaotic && s.parts.length > 2) return s.kind;
	if (s.parts.some(p => p.anchored && p.angles?.some(n => n !== 0))) return (moving?.shape ?? "body") + "-ramp";
	return (moving?.shape ?? "body") + "-contact";
}

export function feedback(rows, previous = {}) {
	const counts = new Map(Object.entries(previous).filter(([k, c]) => mechanisms.includes(k) && Array.isArray(c) &&
		c.length === 2 && c.every(n => Number.isSafeInteger(n) && n >= 0) && c[0] <= c[1]).map(([k, c]) => [k, [...c]]));
	for (const { kind, status } of rows) {
		if (!mechanisms.includes(kind) || status === "error") continue;
		const c = counts.get(kind) ?? [0, 0];
		c[0] += Number(status === "diverged"); c[1]++; counts.set(kind, c);
	}
	return { history: Object.fromEntries(counts), nextWeights: Object.fromEntries([...counts].map(([k, [bad, total]]) =>
		[k, total ? Math.min(4, Math.floor(4 * bad / total)) : 0])) };
}
