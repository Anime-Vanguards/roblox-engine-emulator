import { matchesWarm } from "./branch-scoring.mjs";
import { birthMeasurement } from "./birth.mjs";

export function phaseGroups(clocks) {
	const cohorts = new Map(), unknown = [];
	for (const [index, clock] of clocks.entries()) {
		const birth = clock.birth;
		if (!birth) { unknown.push({ take: index + 1, reason: "birth witness unavailable" }); continue; }
		const measured = birthMeasurement(birth.witness);
		if (measured.ticks !== birth.ticks || !birth.clockId || !birth.sessionId)
			throw new Error("Stored birth phase differs from its native witness or lacks a session identity.");
		const ticks = birth.ticks ?? measured.horizontalBirthTicks ?? null;
		const worldPhase = measured.worldPhase ?? clock.recordedCreationResidue ?? null;
		if (ticks === null && worldPhase === null) { unknown.push({ take: index + 1, reason: measured.reason }); continue; }
		const key = worldPhase === null ? "birth/" + ticks :
			"phase/" + worldPhase + "/" + ticks + "/" + (clock.scheduleKey ?? "unavailable")+(birth.witness.independentClock?"/independent":"");
		const group = cohorts.get(key) ?? { key, ticks, worldPhase, scheduleKey:clock.scheduleKey ?? null,
			frameClock:clock.clock === "frame", setupPosts:birth.witness.setupPosts, schedule:clock.schedule, setupSchedule:clock.setupSchedule, setupYields:clock.setupYields, height:birth.witness.born.p[1], independentClock:Boolean(birth.witness.independentClock), witnessVersion:birth.witness.version, indices:[] };
		group.indices.push(index);
		cohorts.set(key,group);
	}
	return { cohorts, unknown, witnessed: clocks.some(c => c.birth) };
}

export function effectivePhase(clock, requested, group) {
	if (group?.worldPhase != null) return Boolean(clock?.phaseVersion >= 2 && clock.worldPhase === group.worldPhase && clock.phaseSource === "override" &&
		clock.measuredWorldPhase === group.worldPhase && clock.scheduleConfirmed === true);
	if (requested < 4 && !(clock?.phaseVersion >= 2)) return false;
	return clock && clock.birthTicks === requested && (!Object.hasOwn(clock, "measuredBirthTicks") || clock.measuredBirthTicks === requested) &&
		((clock.method === "Adaptive" && clock.source === "override") ||
		(clock.method === "Fixed" && clock.source === "fixed" && requested === 4));
}

const rank = { diverged: 3, error: 2, "within-spread": 1, exact: 0 };

// Keep each comparison intact. A group never uses observations from a different
// birth count as its error envelope or its event distribution.
export function compareBirthPhases(clocks, requested, getClock, compareGroup, compareLegacy, measureCoverage) {
	if (requested == null && !clocks.some(c => c.birth)) return compareLegacy();
	const { cohorts, unknown } = phaseGroups(clocks);
	const groups = [], assessed = [];
	for (const cohort of cohorts.values()) {
		const {ticks,indices,worldPhase,scheduleKey} = cohort;
		if (requested != null && ticks !== requested) continue;
		const clock = getClock(ticks,cohort);
		const group = { ticks, worldPhase, scheduleKey, takes: indices.map(i => i + 1), sessions: [...new Set(indices.map(i => clocks[i].birth.sessionId))], effective: clock ?? null };
		groups.push(group);
		if (!effectivePhase(clock,ticks,cohort)) { group.reason = worldPhase == null ? "r-engine did not confirm the requested birth count" : "r-engine did not confirm the measured creation residue and callback schedule"; continue; }
		// Takes whose setup frames fell in different part-making Async calls (birth.mjs setupYields) start
		// from different scenes: they are not process-history branches of one another.
		const sameYields = g => JSON.stringify(g.setupYields?.length ? g.setupYields : []) === JSON.stringify(cohort.setupYields?.length ? cohort.setupYields : []);
		const phaseIndices = [...cohorts.values()].filter(g => worldPhase == null
			? g.worldPhase == null && g.ticks === ticks : g.worldPhase === worldPhase && sameYields(g)).flatMap(g => g.indices);
		const result = compareGroup(ticks, indices, cohort, phaseIndices);
		group.result = result;
		assessed.push(group);
	}
	const excluded = requested == null ? [] : [...new Set([...cohorts.values()].map(g=>g.ticks).filter(ticks => ticks !== requested))];
	const coverage = assessed.length && assessed.length === groups.length && (requested != null || !unknown.length) ? "full" : "partial";
	const phase = { requested: requested ?? null, coverage, groups, unknown, excluded };
	if (!assessed.length) {
		const none = { position: null, rotation: null, linear: null, angular: null };
		return { status: "error", error: "incomplete birth-phase coverage", first: null, max: none, final: none, spread: none,
			alignment: measureCoverage(), events: { matched: 0, missing: 0, extra: 0 }, items: {}, notes: [], birthPhase: phase };
	}
	const ordered = [...assessed].sort((a,b) => rank[b.result.status] - rank[a.result.status] ||
		(a.result.first?.frame ?? Infinity) - (b.result.first?.frame ?? Infinity) || a.ticks - b.ticks);
	const lead = ordered[0], result = { ...lead.result, birthPhase: phase };
	const branchResults = assessed.map(g=>g.result.branches).filter(Boolean);
	if (branchResults.length) {
		for (const g of assessed) g.branches = g.result.branches;
		result.branches = {primary:branchResults.some(b=>b.primary==="unconfirmed") ? "unconfirmed" : lead.result.branches.primary,
			matchesA:coverage === "full" && branchResults.every(b => b.matchesA === true),
			split:branchResults.some(b=>b.split), matchesB:matchesWarm(branchResults,coverage==="full")};
	}
	const precise=assessed.map(g=>g.result.precision).filter(Boolean);
	if (precise.length) result.precision={bitExact:coverage==="full"&&precise.every(p=>p.bitExact),
		maxUlp:Object.fromEntries(Object.keys(precise[0].maxUlp).map(k=>{
			const values=precise.map(p=>p.maxUlp[k]).filter(Number.isFinite);
			return [k,values.length?Math.max(...values):null];
		})),components:Object.fromEntries([...new Set(precise.flatMap(p=>Object.keys(p.components)))].map(k=>
			[k,Math.max(...precise.map(p=>p.components[k]??0))]))};
	phase.primaryTicks = lead.ticks;
	phase.primaryWorldPhase = lead.worldPhase;
	if (result.first) result.first = { ...result.first, birthTicks: lead.ticks, worldPhase:lead.worldPhase, nativeTakes: lead.takes };
	for (const key of ["max","final","spread"]) {
		result[key] = Object.fromEntries(Object.keys(lead.result[key]).map(quantity => {
			const values = assessed.map(g => g.result[key][quantity]).filter(Number.isFinite);
			return [quantity, values.length ? Math.max(...values) : null];
		}));
	}
	// Each group is a separate r-engine replay. Its callback counts stay identified
	// with that replay, and the scenario total covers all assessed groups.
	result.events = Object.fromEntries(["matched","missing","extra"].map(k => [k,assessed.reduce((n,g)=>n + g.result.events[k],0)]));
	if (assessed.some(g => g.result.alignment.coverage === "partial")) {
		result.alignment = { ...result.alignment, coverage: "partial",
			lastGridFrame: Math.min(...assessed.map(g => g.result.alignment.lastGridFrame)) };
	}
	if (coverage !== "full" && result.status !== "diverged") {
		result.assessedStatus = result.status;
		result.status = "error"; result.error = "incomplete birth-phase coverage";
	}
	if (assessed.length === 1) {
		lead.status = lead.result.status;
		delete lead.result;
	}
	return result;
}

const replayGroups = 4;

// The scene as one birth-phase cohort replays it: its frame clock, witness and, with a known world phase, its recorded
// step schedule (runPhysicsBatchAsync turns replayDt into --frame-times).
export function cohortSpec(s, cohort) {
	return {...s, replayFrameClock:cohort.frameClock && cohort.schedule != null, witnessHeight:cohort.height, independentClock:cohort.independentClock,
		...(cohort.worldPhase != null && cohort.schedule ? {replayDt:cohort.schedule,setupDt:cohort.setupSchedule,setupYields:cohort.setupYields} : {})};
}

// Whether replayBirthPhases replays a scene with the birth witness (observeSteps).
export function observesSteps(clocks) {
	return clocks.some(t => Object.values(t).some(c => c.physicalSteps || c.birth?.witness?.sceneDgt != null || c.recordedCreationResidue != null));
}

// groupsAtOnce: phase groups replayed at once (the board pool's queue, board-pool.mjs, takes them all and runs them heaviest
// first over its own workers).
export async function replayBirthPhases(items, runs, prepared, requested, runPhase, groupsAtOnce = replayGroups) {
	const replays = new Map();
	if (!runs.some(r => r.physicsClock || r.physicsClockBySide || !Object.hasOwn(r, "physicsClock"))) return replays;
	const byPhase = new Map();
	for (const [j, s] of items.entries()) {
		const clocks = prepared.get(s.name)?.clocks;
		if (!clocks?.length || !clocks.some(t => Object.values(t).some(v => v.birth))) continue;
		const needed = new Map();
		const observeSteps = observesSteps(clocks);
		try {
			for (const side of Object.keys(clocks[0])) {
				const { cohorts } = phaseGroups(clocks.map(t => t[side]));
				const current = runs[j].physicsClockBySide?.[side] ?? runs[j].physicsClock;
				for (const cohort of cohorts.values()) {
					if (requested != null && cohort.ticks !== requested) continue;
					if (observeSteps || !effectivePhase(current,cohort.ticks,cohort)) needed.set(cohort.key,cohort);
				}
			}
		} catch (error) {
			prepared.set(s.name, { ok: false, error });
			continue;
		}
		for (const cohort of needed.values()) {
			const phase = cohort.worldPhase;
			const key = (phase == null ? "birth/" + cohort.ticks : "world/" + phase) + "/" + observeSteps + "/" + cohort.frameClock;
			const group = byPhase.get(key) ?? { count:phase == null ? cohort.ticks : null, phase, observeSteps, members:[] };
			group.members.push({s,cohort});
			byPhase.set(key,group);
		}
	}
	// Up to replayGroups phase groups replay at once: one at a time, a chunk of heavy scenes waited for each group's
	// slowest scene in turn. Results go in in group order, so a row's messages keep their order.
	const batches = [...byPhase.values()], results = new Array(batches.length);
	let next = 0;
	await Promise.all(Array.from({ length: Math.min(groupsAtOnce, batches.length) }, async () => {
		while (next < batches.length) {
			const g = next++, {count, phase, members, observeSteps} = batches[g];
			const specs = members.map(({s,cohort}) => cohortSpec(s, cohort));
			results[g] = await runPhase(specs, count, observeSteps, phase);
		}
	}));
	for (const [g, {members}] of batches.entries()) {
		const measured = results[g];
		for (const [j,{s,cohort}] of members.entries()) {
			const groups = replays.get(s) ?? new Map();
			groups.set(cohort.key,measured[j]);
			replays.set(s,groups);
		}
	}
	return replays;
}
