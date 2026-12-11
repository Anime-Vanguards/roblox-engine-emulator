// Keep authored observations at their callback ordinal when physical clocks lose alignment.
export function partialMotionSummary(row) {
	if (row.timeCoverage !== "partial") return "";
	const details = ["incomplete time coverage"];
	for (const [role, side] of Object.entries(row.sides ?? {})) {
		const alignment = side.alignment;
		if (alignment?.coverage !== "partial") continue;
		details.push(`${role} shared through PH${alignment.lastGridFrame}/${alignment.requestedFrames}`);
		const observations = new Map();
		const groups = side.birthPhase?.groups.flatMap(g => g.result ? [g.result] : []) ?? [];
		for (const result of groups.length ? groups : [side]) {
			for (const note of result.notes ?? []) {
				if (note.scope !== "authored checkpoint outside shared time") continue;
				const key = `PH${note.frame} ${note.label}`;
				if (!observations.has(key)) observations.set(key, {rEngine: [], studio: []});
				const values = observations.get(key);
				values.rEngine.push(note.rEngine);
				values.studio.push(...note.roblox);
			}
		}
		for (const [label, values] of observations)
			details.push(`${label} outside shared time (r-engine ${range(values.rEngine)}, Studio ${range(values.studio)})`);
	}
	return details.join("; ");
}

function range(samples) {
	const unique = new Set(samples.map(values => values.length ? values.join(", ") : "(absent)"));
	if (unique.size === 1) return [...unique][0];
	const numbers = [...unique].map(Number);
	if (numbers.length && numbers.every(Number.isFinite))
		return Math.min(...numbers) + " to " + Math.max(...numbers);
	return [...unique].join(" / ");
}
