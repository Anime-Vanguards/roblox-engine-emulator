// A board ran every scene twice in r-engine: once at the default creation phase (Pass 1), then again in each birth phase its
// takes were recorded in (replayBirthPhases). A scene whose takes all carry birth witnesses and observe physics steps
// replays every phase whatever Pass 1 found, and its row is scored from the replays alone, so Pass 1 is skipped for it.
// Its row is first scored against a stand-in run that knows no errors and no messages; if the scoring reaches for
// anything else of Pass 1 (its trace, clock or witness), or a replay of the scene failed, Pass 1 runs after all and the
// row is scored again from it, exactly as before.
// Kill switch: AV_SKIP_PASS1=0 (AV_BOARD_FAST=0 turns it off with the other board speedups).
import { phaseGroups } from "./birth-comparison.mjs";

export function pass1SkipOff(env = process.env) {
	if (env.AV_BOARD_FAST === "0") return "AV_BOARD_FAST=0";
	if (env.AV_SKIP_PASS1 === "0") return "AV_SKIP_PASS1=0";
	return null;
}

// Whether replayBirthPhases replays at least one phase of this scene regardless of what Pass 1 measured.
export function replaysAlone(s, entry, requested) {
	if (s.context === "loopback" || !entry?.ok) return false;
	const clocks = entry.clocks;
	if (!clocks?.length || !clocks.some(t => Object.values(t).some(v => v.birth))) return false;
	const observeSteps = clocks.some(t => Object.values(t).some(c => c.physicalSteps || c.birth?.witness?.sceneDgt != null || c.recordedCreationResidue != null));
	if (!observeSteps) return false;
	try {
		for (const side of Object.keys(clocks[0])) {
			const { cohorts } = phaseGroups(clocks.map(t => t[side]));
			for (const cohort of cohorts.values()) if (requested == null || cohort.ticks === requested) return true;
		}
	} catch { return false; }
	return false;
}

// What replayBirthPhases sees for a skipped scene: no physics clock, so it replays the scene's phases.
export const skippedRun = () => ({ errors: [], messages: [], skipped: true });

// What score() sees for a skipped scene: no errors and no messages; touching anything else marks the row as needing
// Pass 1 (state.needed) and throws, and the caller then discards whatever score() returned or threw.
export class Pass1Needed extends Error {}
export function standInRun(state) {
	const base = { errors: [], messages: [] };
	const need = () => { state.needed = true; throw new Pass1Needed("this row needs the scene's Pass 1 run"); };
	return new Proxy(base, {
		get(target, key) { return key === "errors" || key === "messages" ? target[key] : need(); },
		has: need, ownKeys: need, getOwnPropertyDescriptor(target, key) { return key === "errors" || key === "messages" ? Reflect.getOwnPropertyDescriptor(target, key) : need(); },
	});
}
