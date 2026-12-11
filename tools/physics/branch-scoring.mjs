import { firstBitDifference } from "./precision.mjs";
import { compare } from "./trace.mjs";

// A and B describe process history in Studio. The position in the fixture array
// does not identify a fresh session or an immediate repeat.
export function nativeBranchEvidence(scene, takes, clocks) {
	const entries = takes.map((trace, i) => ({trace, clock: clocks[i]}));
	const cold = entries.filter(({clock}) => clock.order?.ordinal === 0 &&
		clock.order.previousSource === null && clock.order.session);
	const warm = entries.filter(({clock}) => clock.order?.ordinal > 0 &&
		clock.order.previousSource === scene.hash && clock.order.session);

	function disagreement(rows) {
		for (const entry of rows.slice(1)) {
			const first = firstBitDifference(rows[0].trace, entry.trace, scene.frames);
			if (first) return {takes: [rows[0].clock.take, entry.clock.take], first};
		}
		return null;
	}

	const difference = disagreement(entries);
	const coldDifference = disagreement(cold);
	const coldSessions = new Set(cold.map(e => e.clock.order.session));
	const warmAlternatives = cold.length ? warm.filter(e => firstBitDifference(e.trace, cold[0].trace, scene.frames)) : [];
	let scoringClass = "unconfirmed";
	if (entries.length >= 2 && !difference) scoringClass = "repeatable";
	else if (coldSessions.size >= 2) {
		if (coldDifference) scoringClass = "cold-spread";
		else if (warmAlternatives.length) scoringClass = "cold-exact";
	}
	return {scoringClass, difference, coldDifference, cold, warmAlternatives};
}

export function compareNativeBranches(scene, actual, takes, clocks, evidence = nativeBranchEvidence(scene, takes, clocks)) {
	const {scoringClass, difference, coldDifference, cold, warmAlternatives} = evidence;
	const branches = {scoringClass, primary: scoringClass, difference, coldDifference,
		coldTakes: cold.map(e => e.clock.take), warmTakes: warmAlternatives.map(e => e.clock.take),
		split: scoringClass === "cold-exact", matchesA: null, matchesB: null};
	const strict = {...scene, strictTrajectory: true};
	if (scoringClass === "cold-spread") {
		const result = compare(strict, actual, takes);
		result.precision.bitExact = false;
		if (result.status === "exact") result.status = "within-spread";
		branches.primary = "envelope";
		result.branches = branches;
		return result;
	}

	// Classify with every native take at this phase. Align trajectories only
	// with takes recorded on this particular callback schedule.
	const same = (a, b) => !firstBitDifference(a, b, scene.frames);
	const primary = scoringClass === "cold-exact" ? takes.find(t => same(t, cold[0].trace)) : takes[0];
	const result = compare(strict, actual, [primary ?? takes[0]]);
	result.branches = branches;
	if (scoringClass === "unconfirmed" || !primary) {
		// Up to the takes' first bit difference every take is one and the same
		// recording. r-engine diverging before it left Roblox where Roblox repeats itself,
		// whichever branch the later frames belong to.
		const split = nativeSplit(scene, takes);
		const all = split == null ? null : compare(strict, actual, takes);
		// (on a grid whose frames are the native PH, so the two frame numbers compare)
		const samePH = !all?.alignment || ["matching measured physics steps", "verified 60 Hz"].includes(all.alignment.method) ||
			all.first?.label === "physics clock";
		if (all?.status === "diverged" && samePH && all.first && all.first.frame < split) {
			branches.primary = "before native split";
			branches.nativeSplitFrame = split;
			all.branches = branches;
			all.precision.bitExact = false;
			return all;
		}
		branches.primary = "unconfirmed";
		result.status = "error";
		result.error = "branch unconfirmed";
		result.precision.bitExact = false;
		return result;
	}
	if (branches.split) branches.primary = "cold";
	if (result.alignment.coverage !== "full") {
		result.precision.bitExact = false;
		return result;
	}
	const mismatch = firstBitDifference(actual, primary, scene.frames);
	result.precision.bitExact = !mismatch;
	branches.matchesA = !mismatch;
	if (branches.split) {
		const alternatives = takes.filter(t => warmAlternatives.some(e => same(t, e.trace)));
		if (alternatives.length) {
			branches.matchesB = alternatives.some(t => same(actual, t));
			result.spread = compare(strict, primary, [primary, ...alternatives]).spread;
		}
	}
	result.status = mismatch ? "diverged" : "exact";
	result.first = mismatch;
	return result;
}

// The first PH at which any take differs bit for bit from the first one, or null
// for a single take or takes that never differ.
export function nativeSplit(scene, takes) {
	let split = null;
	for (const take of takes.slice(1)) {
		const first = firstBitDifference(takes[0], take, scene.frames);
		if (first && (split == null || first.frame < split)) split = first.frame;
	}
	return split;
}

export function matchesWarm(results, fullCoverage = true) {
	if (!fullCoverage || !results.some(r => r?.split)) return null;
	const matches = results.map(r => r?.split ? r.matchesB : r?.matchesA);
	return matches.includes(false) ? false : matches.every(value => value === true) ? true : null;
}
