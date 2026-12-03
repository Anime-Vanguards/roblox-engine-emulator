import { firstBitDifference } from "./precision.mjs";
import { compare } from "./trace.mjs";

// A and B are labels for the native process history. A take's array index alone says nothing
// about which other scenarios that Studio process ran before it.
export function compareNativeBranches(scene, actual, takes, clocks, scoringClass) {
	if (scoringClass && !["cold-spread", "cold-exact", "repeatable", "unconfirmed"].includes(scoringClass))
		throw new Error("Unknown fixture scoring class: " + scoringClass);
	if (scoringClass === "cold-spread") {
		const result = compare({...scene, strictTrajectory:true}, actual, takes);
		result.precision.bitExact = false;
		if (result.status === "exact") result.status = "within-spread";
		result.branches = {scoringClass, primary:"envelope", split:false, matchesA:null, matchesB:null};
		return result;
	}
	const entries = takes.map((trace,i) => ({ trace, clock: clocks[i] }));
	const same = (a,b) => !firstBitDifference(a,b,scene.frames);
	const stable = rows => rows.every(entry => same(entry.trace, rows[0].trace));
	const cold = entries.filter(({clock}) => clock.order?.ordinal === 0 && clock.order.previousSource === null && clock.order.session);
	const warm = entries.filter(({clock}) => clock.order?.ordinal > 0 && clock.order.previousSource === scene.hash && clock.order.session);
	const large = scene.tags.has("chaotic") || scene.tags.has("pile") || scene.tags.has("chain") ||
		entries.some(({clock}) => clock.bodyCreations?.workspaceEntries >= 30);
	function disagreement(rows) {
		const reference = rows[0];
		for (const entry of rows.slice(1)) {
			const first = firstBitDifference(reference.trace, entry.trace, scene.frames);
			if (first) return {takes:[reference.clock.take, entry.clock.take], first};
		}
		return null;
	}
	const coldDifference = disagreement(cold);
	const warmDifference = disagreement(warm);
	const repeatable = entries.length >= 2 && (!large || scoringClass === "repeatable") && stable(entries);
	const primary = cold[0] ?? entries[0];
	const secondary = warm[0];
	const result = compare(scene, actual, [primary.trace]);
	const split = Boolean(!coldDifference && !warmDifference && cold.length && secondary && !same(primary.trace,secondary.trace));
	const evidence = { scoringClass, primary: cold.length ? "cold" : repeatable ? "repeatable" : "unconfirmed",
		coldDifference, warmDifference, coldTakes: cold.map(e=>e.clock.take), warmTakes: warm.map(e=>e.clock.take), split, matchesA:null, matchesB:null };
	result.branches = evidence;
	if (scoringClass === "unconfirmed" || coldDifference || (scoringClass === "repeatable" && !stable(entries)) || (!cold.length && (!repeatable || scoringClass === "cold-exact"))) {
		evidence.primary = "unconfirmed";
		result.status = "error"; result.error = "branch unconfirmed";
		result.precision.bitExact = false;
		return result;
	}
	const mismatch = firstBitDifference(actual,primary.trace,scene.frames);
	const complete = trace => trace.alignment?.coverage === "full";
	result.precision.bitExact = !mismatch && complete(result);
	evidence.matchesA = complete(result) ? !mismatch : null;
	if (scoringClass === "cold-exact" && warm.length) {
		const warmMatches = warm.map(entry => ({take:entry.clock.take, match:same(actual,entry.trace)}));
		evidence.warmMatches = warmMatches;
		evidence.split = warm.some(entry => !same(primary.trace,entry.trace));
		evidence.matchesB = complete(result) && evidence.split ? warmMatches.some(row=>row.match) : null;
	} else if (split) {
		const againstB = compare(scene, actual, [secondary.trace]);
		evidence.matchesB = complete(againstB) ? same(actual,secondary.trace) : null;
	}
	if (split) result.spread = compare(scene, primary.trace, [primary.trace, secondary.trace]).spread;
	if (result.precision.bitExact) { result.status = "exact"; result.first = null; return result; }
	if (!complete(result)) return result;
	result.first = mismatch;
	result.status = "diverged";
	if (!scoringClass && large && split) {
		// A binary32 rounding difference alone does not establish chaotic spread.
		const separation = compare({...scene, strictTrajectory:true}, secondary.trace, [primary.trace]);
		if (complete(separation) && separation.status === "diverged") {
			const envelope = compare(scene, actual, [primary.trace,secondary.trace]);
			result.spread = envelope.spread;
			if (complete(envelope) && ["exact","within-spread"].includes(envelope.status)) {
				result.status = "within-spread"; result.first = null;
			}
		}
	}
	return result;
}

export function matchesWarm(results, fullCoverage = true) {
	if (!fullCoverage || !results.some(r => r?.split)) return null;
	const matches = results.map(r => r?.split ? r.matchesB : r?.matchesA);
	return matches.includes(false) ? false : matches.every(value => value === true) ? true : null;
}
