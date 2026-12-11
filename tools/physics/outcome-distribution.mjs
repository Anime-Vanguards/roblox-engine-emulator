// These thresholds select what to compare. The measured outcome values still use the
// ordinary float32 and between-take tolerances when r-engine is scored.
const z = 1.96, precision = 0.20;
const targetTakes = Math.ceil(z * z * (1 / (4 * precision * precision) - 1));

function interval(count, total) {
	const p = count / total, v = z * z / total;
	const center = (p + v / 2) / (1 + v);
	const radius = z * Math.sqrt((p * (1-p) + v / 4) / total) / (1 + v);
	return [Math.max(0, center - radius), Math.min(1, center + radius)];
}

function numericFeature(label, values, threshold) {
	const reference = values.slice(1);
	if (!reference.every(Number.isFinite)) return null;
	const sorted = [...reference].sort((a,b) => a-b), range = sorted.at(-1) - sorted[0];
	if (range <= threshold) return null;
	const cuts = [];
	for (let i = 1; i < sorted.length; i++) {
		if (sorted[i] - sorted[i-1] > threshold) cuts.push((sorted[i] + sorted[i-1]) / 2);
	}
	const band = v => Number.isFinite(v) ? cuts.reduce((n, cut) => n + Number(v > cut), 0) : null;
	return { label, range, threshold, strength: range / threshold, cuts, bands: values.map(band), values };
}

function distribution(reason, groups, actual, count, trigger) {
	const classes = groups.map(g => ({ ...g, count: g.takes.length, fraction: g.takes.length / count,
		interval95: interval(g.takes.length, count) }));
	return { reason, trigger, classes, rEngineClass: actual, total: count, targetTakes, confidence: 0.95,
		precision, needsMoreTakes: count < targetTakes };
}

export function rangeDistribution(trigger, count) {
	return distribution("trajectory spread", [{ label: "observed endpoint range", takes: Array.from({ length: count }, (_,i) => i+1) }],
		"observed endpoint range", count, trigger);
}

// The tower's authored observations report the top and base on the same PH frame.
// Relative height distinguishes an upright stack from a collapsed stack as a whole.
function towerFeature(parts, traces) {
	let heights = traces.map(t => {
		const notes = t.outcomeNotes ?? t.notes;
		const top = notes.get("top-height")?.at(-1), base = notes.get("base-height")?.at(-1);
		return top && base && top.frame === base.frame ? Number(top.value) - Number(base.value) : null;
	});
	const starts = parts.flatMap(p => p.rows[1]?.start ? [p.rows[1].start[1]] : []);
	if (starts.length < 2) return null;
	// A scheduled height note can fall beyond the shared clock. For an authored
	// tower with unique top and bottom bodies, read their poses at the common end.
	if (traces.every(t => t.outcomeNotes && t.notes.has("top-height") && t.notes.has("base-height"))) {
		const top = parts.filter(p => p.rows[1]?.start?.[1] === Math.max(...starts));
		const base = parts.filter(p => p.rows[1]?.start?.[1] === Math.min(...starts));
		if (top.length === 1 && base.length === 1) heights = traces.map((_, i) => {
			const a = top[0].rows[i]?.end, b = base[0].rows[i]?.end;
			return a && b ? a[1] - b[1] : null;
		});
	}
	const initial = Math.max(...starts) - Math.min(...starts);
	const values = heights.slice(1);
	if (initial < 4 || !values.every(Number.isFinite) || Math.min(...values) > initial * 0.25 || Math.max(...values) < initial * 0.75) return null;
	return { label: "top height above base", threshold: initial / 2, values: heights,
		bands: heights.map(y => Number.isFinite(y) ? (y < initial / 2 ? "toppled" : "standing") : null) };
}

export function endpointDistribution(parts, traces) {
	const count = traces.length - 1;
	const tower = towerFeature(parts, traces);
	let features = [], strongest = null;
	for (const p of parts) {
		const endpoints = p.rows.map(r => r?.end);
		if (endpoints.slice(1).every(v => v !== undefined) && endpoints.slice(1).some(v => v === null) && endpoints.slice(1).some(Array.isArray)) {
			features.push({ label: p.label, bands: endpoints.map(v => v === undefined ? null : v === null ? "gone" : "present") });
		}
		for (const [i, axis] of ["X", "Y", "Z"].entries()) {
			const f = numericFeature(p.label + " final " + axis, endpoints.map(r => r?.[i]), p.threshold);
			if (!f) continue;
			if (!strongest || f.strength > strongest.strength) strongest = f;
			if (f.cuts.length) features.push(f);
		}
		const angles = p.rows.map(r => r?.restAngle);
		const rotation = numericFeature(p.label + " rest rotation (degrees)", angles, 45);
		if (rotation) {
			if (!strongest || rotation.strength > strongest.strength) strongest = rotation;
			if (rotation.cuts.length) features.push(rotation);
		}
	}
	if (tower) features = [tower];
	if (!features.length && !strongest) return null;
	const main = tower ?? strongest ?? features[0];
	const trigger = { label: main.label, threshold: main.threshold ?? null, values: main.values?.slice(1) ?? main.bands.slice(1) };
	if (!features.length) {
		const result = rangeDistribution(trigger, count);
		result.reason = "endpoint spread";
		return result;
	}
	const signatures = traces.map((_,i) => features.map(f => f.bands[i]));
	const key = a => JSON.stringify(a);
	const groups = new Map();
	for (let i = 1; i < signatures.length; i++) {
		const k = key(signatures[i]);
		if (!groups.has(k)) groups.set(k, { label: tower ? signatures[i][0] : "outcome " + (groups.size + 1), takes: [] });
		groups.get(k).takes.push(i);
	}
	if (!tower && main.values) for (const group of groups.values()) {
		const observed = group.takes.map(i => main.values[i]);
		group.observation = { label: main.label, min: Math.min(...observed), max: Math.max(...observed) };
	}
	const actual = groups.get(key(signatures[0]))?.label ?? null;
	return distribution("distinct endpoints", [...groups.values()], actual, count, trigger);
}
