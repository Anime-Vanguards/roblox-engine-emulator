// Clock coordinates below use r-engine frames (1/60 s). The physics scheduler reports
// both rounded forms of its 1/240 s quantum. Other finite steps keep their measured dt.
const tolerance = 1e-9;

function timeline(clock, frames, stopAtHold) {
	if (clock.source === "unavailable") return null;
	if (clock.ticks) {
		if (clock.ticks.length !== frames || clock.ticks.some(n => n !== null && (!Number.isSafeInteger(n) || n < 0)))
			throw new Error("Invalid per-PH physical clock.");
		const ends = new Float64Array(frames + 1);
		for (const [i,n] of clock.ticks.entries()) {
			if (n === null || (stopAtHold && n === 0)) return ends.subarray(0,i+1);
			ends[i+1] = ends[i] + n / 4;
		}
		return ends;
	}
	if (!clock.dt) return Float64Array.from({ length: frames + 1 }, (_, f) => f);
	if (clock.dt.length !== frames) throw new Error("motion cadence does not cover every recorded PH frame");
	const ends = new Float64Array(frames + 1);
	for (let i = 0; i < frames; i++) {
		const dt = clock.dt[i];
		if (!Number.isFinite(dt) || dt <= 0) throw new Error("invalid simulated step in motion cadence");
		const n = Math.round(dt * 240), word = Math.fround(dt);
		const quantum = n > 0 && (word === Math.fround(n / 240) || word === Math.fround(n * Math.fround(1 / 240)));
		ends[i + 1] = ends[i] + (quantum ? n / 4 : dt * 60);
	}
	return ends;
}

function grid(ends, frames) {
	const points = [];
	let hi = 0;
	for (let f = 0; f <= frames; f++) {
		while (hi < ends.length - 1 && ends[hi] < f - tolerance) hi++;
		if (Math.abs(ends[hi] - f) <= tolerance) points.push({ lo: hi, hi, weight: 0 });
		else {
			if (!hi || ends[hi] < f) throw new Error("motion time outside recorded support");
			points.push({ lo: hi - 1, hi, weight: (f - ends[hi-1]) / (ends[hi] - ends[hi-1]) });
		}
	}
	return points;
}

function bodyAt(left, right, weight) {
	const row = left.map((v, i) => v === right[i] ? v : v + weight * (right[i] - v));
	if (left.slice(3, 7).every((v, i) => v === right[i + 3])) return row;
	const a = left.slice(3, 7), b = right.slice(3, 7);
	const ma = Math.hypot(...a), mb = Math.hypot(...b);
	if (!(ma > 0 && mb > 0)) throw new Error("cannot interpolate an empty rotation");
	let dot = 0;
	for (let i = 0; i < 4; i++) { a[i] /= ma; b[i] /= mb; dot += a[i] * b[i]; }
	if (dot < 0) { dot = -dot; for (let i = 0; i < 4; i++) b[i] = -b[i]; }
	const angle = Math.acos(Math.min(1, dot));
	const wa = dot > 1 - 1e-12 ? 1 - weight : Math.sin((1 - weight) * angle) / Math.sin(angle);
	const wb = dot > 1 - 1e-12 ? weight : Math.sin(weight * angle) / Math.sin(angle);
	const q = a.map((v, i) => wa * v + wb * b[i]), norm = Math.hypot(...q);
	for (let i = 0; i < 4; i++) row[3 + i] = q[i] / norm;
	return row;
}

function sampleItems(items, points, lastNative, stats) {
	if (lastNative < points.length && points.every((p, i) => p.lo === i && p.hi === i)) return items;
	const sampled = new Map();
	for (const [label, item] of items) {
		const rows = new Map(), uncertain = new Set(), sampledSource = new Set(), source = item.rows;
		for (const [f, { lo, hi, weight }] of points.entries()) {
			const left = source.get(lo), right = source.get(hi);
			let value = left;
			if (lo !== hi) {
				if (Array.isArray(left) !== Array.isArray(right) || (!left && left !== right)) {
					uncertain.add(f);
					stats.uncertainLifecycleSamples++;
				} else if (item.kind === "f" && left && right) value = bodyAt(left, right, weight);
			}
			if (value !== undefined) rows.set(f, value);
			if (value !== undefined && !uncertain.has(f)) {
				sampledSource.add(lo);
				sampledSource.add(hi);
			}
		}
		// A body can be born and disappear completely between two r-engine samples.
		// Account for every observed present/gone run inside common physical time.
		let run = null;
		for (const [ph, row] of source) {
			if (ph > lastNative) break;
			const state = row === null ? "gone" : "present";
			if (run?.state !== state) {
				if (run && !run.seen) stats.unsampledRuns.push([label, run.first, run.last, run.state]);
				run = { first: ph, state, seen: false };
			}
			run.last = ph;
			if (sampledSource.has(ph)) run.seen = true;
		}
		if (run && !run.seen) stats.unsampledRuns.push([label, run.first, run.last, run.state]);
		sampled.set(label, { kind: item.kind, rows, ...(uncertain.size ? { uncertain } : {}) });
	}
	return sampled;
}

function interval(ends, f) {
	if (f === 0) return [0, 0];
	return ends && f < ends.length ? [ends[f-1], ends[f]] : null;
}

function alignTrace(trace, ends, points, horizon, stats, fixedEvents, unassessedNotes) {
	if (fixedEvents) return trace;
	const lastGrid = points.length - 1;
	if (!ends || ends.length <= (trace.motionClock?.ticks?.length ?? -1) || ends.at(-1) > lastGrid + tolerance) {
		for (const [label, item] of trace.items) {
			const first = item.rows.keys().next().value;
			if (first > 0 && (!ends || first >= ends.length || ends[first] > lastGrid + tolerance)) stats.unassessedItems.push(label);
		}
	}
	const outcomeNotes = new Map();
	for (const [label, notes] of trace.notes) {
		const covered = notes.filter(n => !unassessedNotes.has(n.frame) && (n.frame === 0 || ends && ends[n.frame] <= horizon + tolerance));
		if (covered.length) outcomeNotes.set(label, covered);
	}
	const events = new Map();
	for (const [label, records] of trace.events) {
		const assessed = [];
		for (const event of records) {
			const bounds = interval(ends, event.frame);
			if (!bounds || (bounds[0] >= horizon - tolerance && bounds[1] > horizon + tolerance)) { stats.tailEvents++; continue; }
			const crossing = bounds[1] > horizon + tolerance;
			if (crossing) stats.boundaryEvents++;
			assessed.push({ ...event, nativeFrame: event.frame, frame: bounds[1], bounds, crossing });
		}
		if (assessed.length) events.set(label, assessed);
	}
	let lastNative = points.at(-1).lo;
	while (ends && lastNative < ends.length - 1 && ends[lastNative+1] <= horizon + tolerance) lastNative++;
	let items = sampleItems(trace.items, points, lastNative, stats);
	if (stats.unassessedItems.length) {
		items = new Map(items);
		for (const label of stats.unassessedItems) items.delete(label);
	}
	return { ...trace, items, events, outcomeNotes, unassessedNotes };
}

function support(points, ends, frame, checkpoint) {
	if (checkpoint) {
		const bounds = interval(ends, frame);
		return { ph: frame, intervalSeconds: bounds?.map(v => v / 60) ?? null };
	}
	const p = points[frame];
	if (!p) return null;
	return { sourceFrames: [p.lo, p.hi], seconds: ends ? [ends[p.lo] / 60, ends[p.hi] / 60] : [0, 0], weight: p.weight };
}

export function prepareTimeComparison(frames, actual, takes) {
	const all = [actual, ...takes];
	const physical = takes.some(t => t.motionClock?.ticks);
	const clocks = [actual.motionClock ?? { source: "r-engine 60 Hz" }, ...takes.map(t => t.motionClock ?? { source: "unavailable" })]
		.map(c => physical && !c.ticks ? { source:"unavailable" } : c);
	const identicalSteps = Boolean(physical && clocks[0].ticks && clocks.every(c => c.ticks?.length === frames &&
		c.ticks.every((n,i) => n !== null && n === clocks[0].ticks[i])));
	const times = clocks.map(clock => timeline(clock, frames, !identicalSteps));
	const missing = times.some(t => !t);
	const fixed = !physical && clocks.slice(1).every(c => c.source === "verified frame clock");
	const horizon = identicalSteps ? times[0].at(-1) : Math.min(frames, ...times.map(t => t?.at(-1) ?? 0));
	const last = identicalSteps ? frames : Math.min(frames, Math.floor(horizon + tolerance));
	const points = times.map(t => identicalSteps ? Array.from({length:frames+1},(_,i)=>({lo:i,hi:i,weight:0})) : grid(t ?? [0], last));
	const checkpointsOnly = all.every(t => !t.items.size && !t.events.size &&
		[...t.notes.values()].every(list => list.every(n => n.frame === 0))) && all.some(t => t.notes.size);
	const stats = clocks.map((clock, i) => {
		const direct = points[i].filter(p => p.lo === p.hi).length;
		const steps = clock.ticks;
		const horizontalFrames = clock.horizontalFrames ?? [];
		const qualified = steps?.filter(n=>n != null).length ?? 0;
		const channel = !qualified ? "unresolved" : !horizontalFrames.length ? "gravity and translation" :
			horizontalFrames.length === qualified ? "horizontal displacement" : "gravity and horizontal displacement";
		const physicalStats = steps && { channel:clock.independent?.recovered.length ? channel+" with independent free body" : channel,
			...(clock.independent ? { independent:clock.independent } : {}), ...(horizontalFrames.length ? { horizontalFrames } : {}), heldFrames: [], unknownFrames: [], reasons:clock.reasons ?? {}, observedSteps:steps,
			...(clock.integrations ? { integrations:clock.integrations, unresolvedStrideFrames:clock.integrations.flatMap((v,j)=>v?[]:[j+1]) } : {}),
			physicalSeconds: steps.includes(null) ? null : steps.reduce((sum,n) => sum+n,0)/240, assessedThroughPH:times[i].length-1 };
		if (steps) for (const [j,n] of steps.entries()) {
			if (n === 0) physicalStats.heldFrames.push(j+1);
			if (n === null) physicalStats.unknownFrames.push(j+1);
		}
		return { source: clock.source, durationSeconds: times[i] ? times[i].at(-1) / 60 : null, ...(physicalStats ? { physical:physicalStats } : {}),
			directSamples: direct, interpolatedSamples: last + 1 - direct, tailEvents: 0, boundaryEvents: 0, uncertainLifecycleSamples: 0, unassessedItems: [], unsampledRuns: [] };
	});
	// Authored callbacks can run at either edge of a PH interval. Keep a note at
	// its own ordinal, but qualify a physical comparison only at compatible times.
	const unassessedNotes = new Set();
	if (!fixed && !identicalSteps) for (const trace of all) for (const list of trace.notes.values()) for (const n of list) {
		if (!n.frame || unassessedNotes.has(n.frame)) continue;
		const bounds = times.map(t => interval(t, n.frame));
		if (bounds.some(w => !w || w[1] > horizon + tolerance) ||
			Math.min(...bounds.map(w => w[1])) - Math.max(...bounds.map(w => w[0])) <= tolerance) unassessedNotes.add(n.frame);
	}
	const aligned = all.map((t, i) => identicalSteps ? {
		...t, events:new Map([...t.events].map(([label,list])=>[label,list.map(e=>({...e,nativeFrame:e.frame,bounds:interval(times[i],e.frame)}))])),
	} : alignTrace(t, times[i], points[i], horizon, stats[i], fixed, unassessedNotes));
	const complete = checkpointsOnly || (!missing && last === frames && times.every(t=>t.length===frames+1) &&
		!unassessedNotes.size && stats.every(s => !s.boundaryEvents && !s.tailEvents && !s.uncertainLifecycleSamples && !s.unassessedItems.length && !s.unsampledRuns.length));
	const method = checkpointsOnly ? "PH0 checkpoint" : missing ? (physical ? "PH0 only (physical clock unavailable)" : "PH0 only (cadence unavailable)") :
		identicalSteps ? "matching measured physics steps" : physical ? "measured physics time" : fixed ? "verified 60 Hz" : "simulated time";
	const summary = { method, coverage: complete ? "full" : "partial", lastGridFrame: last,
		requestedFrames: frames, commonSeconds: horizon / 60, unassessedNoteFrames: [...unassessedNotes].sort((a,b) => a-b), rEngine: stats[0], takes: stats.slice(1) };
	return { frames: last, actual: aligned[0], takes: aligned.slice(1), summary,
		describe(first) {
			const checkpoint = first.field === "note" || first.field === "note count";
			const event = first.field.startsWith("event");
			return { basis: checkpoint ? "authored PH checkpoint" : event ? "event interval" : "common simulation grid",
				seconds: (identicalSteps ? times[0][first.frame] : first.frame) / 60, ...(checkpoint ? { rEngineIntervalSeconds: interval(times[0], first.frame)?.map(v => v/60) ?? null } : {}),
				...(event ? {} : { robloxSources: times.slice(1).map((t, i) => support(points[i+1], t, first.frame, checkpoint)) }) };
		} };
}

export function possibleBoundaryPairs(unmatched, crossing, after, events, fits) {
	const possible = new Set();
	let cursor = 0;
	for (const i of unmatched) {
		if (i <= after) continue;
		const a = events[i];
		for (let j = cursor; j < crossing.length; j++) {
			const b = crossing[j];
			if (!fits(a.value, b.value) || Math.min(a.bounds[1], b.bounds[1]) - Math.max(a.bounds[0], b.bounds[0]) <= tolerance) continue;
			possible.add(i);
			cursor = j + 1;
			break;
		}
	}
	return possible;
}

// Native events carry a PH index, without the callback's sub-frame phase.
// Sharing only one endpoint does not make events in adjacent frames simultaneous.
export function eventTimeGrade(bounds, observed) {
	if (observed.every(w => Math.abs(w[0] - bounds[0]) < tolerance && Math.abs(w[1] - bounds[1]) < tolerance)) return 0;
	const lo = Math.min(...observed.map(w => w[0])), hi = Math.max(...observed.map(w => w[1]));
	if (bounds[0] === bounds[1]) return observed.some(w => w[0] === bounds[0] && w[1] === bounds[1]) ||
		(lo < bounds[0] && bounds[0] < hi) ? 1 : 2;
	return Math.min(hi, bounds[1]) - Math.max(lo, bounds[0]) > tolerance ? 1 : 2;
}
