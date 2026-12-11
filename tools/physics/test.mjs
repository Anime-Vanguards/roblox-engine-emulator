import { compareNativeBranches, nativeBranchEvidence, matchesWarm } from "./branch-scoring.mjs";
import assert from "node:assert/strict";
import test from "node:test";
import { spawnSync } from "node:child_process";
import { digest, here, studio, preludeHash, cohortRanges, rEngineRun, scenarios, scenariosAsync, scenariosDirect, scenariosDirectAsync, setupYieldReplay, useSolver, parseScenario, oneClientCount, secondClient } from "./scenario.mjs";
import { windowRate } from "./cohorts.mjs";
import { parseTrace, compare, frameCadence, clockDivergence } from "./trace.mjs";
import { birthMeasurement, creationInventory, heartbeatWait, isFrameDelta, stepMeasurement, timeResidue, setupDeltas, setupYields, useRateIncreaseRule } from "./birth.mjs";
import { compareBirthPhases, effectivePhase, phaseGroups } from "./birth-comparison.mjs";
import { close32, rotationExcess, spacing } from "./precision.mjs";
import { prepareTimeComparison } from "./time-alignment.mjs";
import { base32, fromBase32, bytes, bytesAsync, checkTruthClients, decode, expandFixture, fixture, matchingRecording, readTimingTruth, serializeFixture, timingTakes, useExpected } from "./truth.mjs";
import { captureLoopbackSessions, loopbackResidues, markdown, options, regression, timingSamplesKey, timingSelection, traceBirth, emptyTrace, agreementText, updateKnown, keepSolverTraces, splitTraceLog } from "./run.mjs";
import { compareBoards, scenarioLine } from "./solver-boards.mjs";
import { explainedRegressions, notComparableLines, regressions, regressionLines } from "./regressions.mjs";
import { scoreDistributions } from "./score-distribution.mjs";
import { timingWindow } from "./performance.mjs";
import { atReferenceClock, measureREngine, qualifyTiming, storedTiming, timingFlag, timingHost } from "./timing-host.mjs";
import { session, attestStudio, selectClock, settleFrames, settleScript, witnessSteps, sameGravitySteps, seedClockComparison, joinBirthPages, solverTraceScene } from "./capture.mjs";
import { readPeFileVersion } from "./pe-version.mjs";
import { ArchiveUnavailable, descriptor, readArchived, storeArchived } from "./archive.mjs";
import { followFrameClock, frameClockFailure, nativeJobTimeout, recoverTimeouts } from "./capture-recovery.mjs";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { atomic, coldFirst, keepAcceptedTakes, residueKey, resumeTakes } from "./truth.mjs";
import { rowFile, rowMemory, rowMeta } from "./row-file.mjs";
import { clusterMove, distanceToStudio, killSwitchDiff, landCheckText, missingGoodRows, verdictOf } from "./land-check.mjs";
import { close, compareSolve, diffText, pairFrame, parseArgs, parseREngineTrace, parseStudioTrace, recordStage, rEngineCounts, solveDiff, stageEntry, studioTake, takeReplay } from "./solve-diff.mjs";
import { boardMetrics, clusterBoard, clustersMarkdown, firstDeparture, sizeClass, stageCell, ulp32, valueKey } from "./clusters.mjs";
import { comparableRows, fixtureKey, indexEntry, indexPath, readIndex, writeIndex } from "./board-index.mjs";
import { getRow, openPack, putRow } from "./score-pack.mjs";
import { DatabaseSync } from "node:sqlite";
import { replaysAlone, skippedRun, standInRun } from "./pass1-skip.mjs";
import { jobQueue, joinPool, machineBudget } from "./board-pool.mjs";
import { exclusiveSession, sessionYield, yieldOff } from "./session-yield.mjs";
import { createHash, randomBytes } from "node:crypto";
import { pathToFileURL } from "node:url";

const s = { name: "test/cube", context: "server", frames: 2, tags: new Set(), hash: "fixture" };

test("a board written from the row file is the board JSON.stringify gives, with rows read back on use", () => {
	const dir = fs.mkdtempSync(path.join(os.tmpdir(), "row-file-"));
	const store = rowFile(path.join(dir, "rows.jsonl"));
	try {
		const full = [
			{ name: "b", status: "diverged", perf: undefined, max: { position: 2 }, clocks: [{ take: 1 }], sides: { server: { alignment: { method: "time" }, note: "é " } } },
			{ name: "a", status: "error", error: "missing truth", perf: undefined },
			{ name: "c", status: "exact", sides: { client: { max: -0 } }, clocks: null },
		];
		for (const row of full) store.add(row);
		assert.deepEqual(store.rows.map(r => r.name), ["b", "a", "c"]);
		assert.equal(store.rows[0].sides.server.alignment.method, "time");
		assert.deepEqual(store.rows[0].clocks, [{ take: 1 }]);
		assert.equal(store.rows[2].sides.client.max, 0);
		assert.equal(store.rows[2].clocks, null);
		assert.ok(!("sides" in store.rows[1]));
		const sorted = [store.rows[1], store.rows[0], store.rows[2]];
		const report = { scoreVersion: 3, solver: "nextgen", totals: { exact: 1 }, rows: sorted, distributions: { rows: [] } };
		store.write(path.join(dir, "board", "scoreboard.json"), report);
		const expected = JSON.stringify({ ...report, rows: [full[1], full[0], full[2]] }) + "\n";
		assert.equal(fs.readFileSync(path.join(dir, "board", "scoreboard.json"), "utf8"), expected);
		assert.throws(() => store.write(path.join(dir, "other.json"), { rows: [{ name: "x" }] }), /must come from this row file/);
	} finally {
		store.close();
		fs.rmSync(dir, { recursive: true, force: true });
	}
});

test("paired boards require the same binary and source and keep solver-specific gaps", () => {
	const row = {name:"test/cube",source:"same source",status:"exact",fixture:"original"};
	const legacy = {solver:"legacy",build:"binary",rows:[row]};
	const nextgen = {solver:"nextgen",build:"binary",rows:[{...row,status:"error",error:"missing truth",fixture:null}]};
	const [paired] = compareBoards(legacy,nextgen).rows;
	assert.equal(paired.legacy.status,"exact");
	assert.equal(paired.nextgen.reason,"missing truth");
	assert.throws(() => compareBoards(legacy,{...nextgen,build:"other"}), /same r-engine binary/);
	assert.throws(() => compareBoards(legacy,{...nextgen,rows:[]}), /different scenario lists/);
	// (--ci scores only the regression gate's NextGen scenes; the corpus workflow scores the rest)
	const gated = compareBoards(legacy,{...nextgen,scope:"regression gate",rows:[]});
	assert.equal(gated.nextgenScope, "regression gate"); assert.equal(gated.rows[0].nextgen, undefined);
	assert.throws(() => compareBoards({...legacy,rows:[]},{...nextgen,scope:"regression gate"}), /different scenario lists/);
	assert.throws(() => compareBoards(legacy,{...nextgen,rows:[{...row,source:"changed"}]}), /scenario source/);
});

test("ordinary, phase-observed and timed NextGen replays request the engine solver", () => {
	const [scene] = scenariosDirect(["seed/spinning-cube"]);
	try {
		useSolver("nextgen");
		for (const [profile,observe] of [[false,false],[false,true],["timing",false]]) {
			const {args} = rEngineRun(scene,os.tmpdir(),["--physics","on"],1,profile,observe);
			assert.deepEqual(args.slice(-2),["--physics-solver","nextgen"]);
		}
	} finally { useSolver("legacy"); }
	assert.ok(!rEngineRun(scene,os.tmpdir()).args.includes("nextgen"));
});

test("studio-version=0.749 marks a NextGen-only scene; another version names the two it accepts", () => {
	const text = header => `-- physics: frames=3 context=server ${header}\nPH.run()\n`;
	const parse = header => parseScenario(here, path.join(here, "scenarios", "test", "pin.luau"), text(header));
	for (const header of ["", "studio-version=0.747", "studio-version=0.747.0.7471481"]) assert.ok(!("studioSolver" in parse(header)), header);
	for (const header of ["studio-version=0.749", "studio-version=0.749.0.7491426"]) {
		const s = parse(header);
		assert.equal(s.studioSolver, "nextgen");
		assert.equal(s.hash, digest(text(header)), "the hash is the text's as written");
	}
	for (const header of ["studio-version=0.748", "studio-version=0.74", "studio-version=0.749.0.1"])
		assert.throws(() => parse(header), /requests Studio .*; write studio-version=0\.747 \(legacy, the default\) or 0\.749 \(a NextGen-only scene\)/);
});

test("a clients=2 loopback scene runs a second player that does nothing and keeps its own sessions and truth", () => {
	const parse = header => parseScenario(here, path.join(here, "scenarios", "test", "two.luau"), `-- physics: frames=3 ${header}\nPH.run()\n`);
	const two = parse("context=loopback clients=2"), one = parse("context=loopback");
	assert.equal(two.clients, 2);
	assert.ok(!("clients" in one));
	for (const header of ["context=client clients=2", "context=server clients=2", "context=loopback clients=3", "context=loopback clients=x"])
		assert.throws(() => parse(header), /clients=2 needs context=loopback/);
	const run = rEngineRun(two, os.tmpdir());
	const at = run.args.indexOf("--client-profile");
	assert.deepEqual(JSON.parse(run.args[at + 1]), [{}, { identity: { name: secondClient } }]);
	assert.match(run.text, new RegExp(`Client = function\\(Context\\)\\nif game:GetService\\("Players"\\)\\.LocalPlayer\\.Name == "${secondClient}" then return end\\n`));
	assert.ok(!rEngineRun(one, os.tmpdir()).args.includes("--client-profile"));
	assert.doesNotThrow(() => oneClientCount([two, { ...two }]));
	assert.throws(() => oneClientCount([one, two]), /session of their own/);
	const truth = clients => ({ takes: [0, 1].map(() => ({ server: { ...(clients ? { clients } : {}) }, client: { ...(clients ? { clients } : {}) } })) });
	assert.doesNotThrow(() => checkTruthClients(two, truth(2)));
	assert.throws(() => checkTruthClients(two, truth()), /without the scene's 2 clients/);
	assert.doesNotThrow(() => checkTruthClients(one, truth()));
});

test("the 16 round-2 denominators retain their source, pin and two timing windows", () => {
	const pinned = JSON.parse(fs.readFileSync(path.join(here, "nextgen/timed.json"), "utf8"));
	const scenes = scenariosDirect(Object.keys(pinned));
	assert.equal(scenes.length, 16);
	try {
		useSolver("nextgen");
		useExpected("nextgen");
		for (const scene of scenes) {
			const truth = readTimingTruth(scene);
			assert.equal(timingTakes(truth).length, 2, scene.name);
			assert.equal(timingSamplesKey(scene, truth), pinned[scene.name], scene.name);
		}
	} finally {
		useSolver("legacy");
		useExpected("legacy");
	}
});

test("a partial trajectory shows off-grid checkpoint differences without counting a full-run peak", () => {
	const note = gap => ({frame:240, label:"max-hinge-gap", scope:"authored checkpoint outside shared time",
		rEngine:[gap], roblox:[["0.00037"]]});
	const row = {name:"chaos/test-chain", context:"server", status:"diverged", timeCoverage:"partial",
		first:{frame:1}, max:{position:.975}, sides:{server:{alignment:{coverage:"partial",lastGridFrame:11,requestedFrames:240},
			birthPhase:{groups:[{result:{notes:[note("208")]}},{result:{notes:[note("241")]}}]}}}};
	const out = markdown({rows:[row],totals:{exact:0,diverged:1,"within-spread":0,error:0}});
	assert.match(out, /1 diverged \(1 with incomplete time coverage\)/);
	assert.match(out, /diverged — incomplete time coverage; server shared through PH11\/240/);
	assert.match(out, /PH240 max-hinge-gap outside shared time \(r-engine 208 to 241, Studio 0\.00037\)/);
	const total = scoreDistributions([row],{rows:[]}).groups[0];
	assert.equal(total.firstDivergences,1);
	assert.equal(total.measuredPeaks,0);
	assert.deepEqual(total.under,[0,0,0,0]);
});

test("score distributions use strict cutoffs, measured first PHs and the same recorded inputs", () => {
	const peaks = [0,.001,.01,.1,1,1];
	const rows = peaks.map((position,i) => ({
		name:"test/"+i, source:"s"+i, fixture:"f", cohort:"published", packages:["CORE","COLLIDE"],
		status:i===0?"exact":"diverged", first:i===0?null:{frame:[0,0,60,61,62,70][i]}, max:{position}
	}));
	rows.push({name:"test/missing",status:"error",max:{position:0},first:{frame:0},packages:["CORE"]});
	rows.push({name:"test/no-pose",status:"diverged",max:{position:null},first:{frame:63},packages:["CORE"]});
	const prior = rows.slice(0,6).map(row=>({...row, max:{position:.05}, first:{frame:60}}));
	prior[3].source = "different scene";
	prior[4].fixture = "different take";
	// a prior board from a CRLF checkout: its fixture is the CRLF bytes' hash, fixtureLF the LF one the rows carry
	Object.assign(prior[1], {fixture:"crlf", fixtureLF:"f"});
	prior[5].roles = {server:{method:"physical",coverage:"partial",throughPH:10}};
	const report = scoreDistributions(rows,{source:"01234567",rows:prior});
	const all = report.groups.find(g=>g.kind==="total");
	assert.deepEqual(all.under,[1,2,3,4]);
	assert.equal(all.measuredPeaks,6);
	assert.equal(all.medianPeak,.055);
	assert.equal(all.firstDivergences,6);
	assert.equal(all.medianFirstPH,61.5);
	assert.equal(all.afterPH60,4);
	assert.equal(all.afterPH60Share,4/6);
	assert.equal(all.comparison.matchedCases,3);
	assert.deepEqual(all.comparison.delta.under,[1,2,0,0]);
	assert.equal(report.groups.find(g=>g.name==="COLLIDE").cases,6);
	assert.deepEqual(report.largest.slice(0,2).map(r=>r.name),["test/4","test/5"]);
	assert.equal(report.largest.length,6);
});

test("the free witness distinguishes fine, half and coarse integrations at equal callback deltas", () => {
	const schedules = [[1,1,1,1], [4], [], [2,2], [1,4]];
	let x=0, y=12, vy=0, tick=0;
	const at=()=>({p:[x,y,3],v:[15,vy,0],g:240,distributedGameTime:String(tick/240)});
	const initial=at(), samples=[];
	let first;
	for (const steps of schedules) {
		for (const stride of steps) { vy-=stride; y+=vy*stride/240; x+=stride/16;tick+=stride; }
		first??=at();
		samples.push([x,Math.fround(y),3,15,vy,0,240,240,Math.fround(1/60),tick/240,1].join(","));
	}
	const w={version:2,sampleFormat:2,signal:"Heartbeat",sceneDgt:"0",born:initial,ph0:initial,ph1:first,
		preGravity:240,setupPosts:0,dt:Math.fround(1/60),samples:samples.join(" ")};
	const measured=stepMeasurement(w,5);
	assert.deepEqual(measured.ticks,[4,4,0,4,5]);
	assert.deepEqual(measured.integrations.map(v=>[v.count,v.fine,v.half,v.coarse]),[[4,4,0,0],[1,0,0,1],[0,0,0,0],[2,0,2,0],[2,1,0,1]]);
	assert.deepEqual(measured.held,[3]);assert.deepEqual(measured.unknown,[]);
	assert.ok(Math.abs(measured.sumSquared[0]-4)<.002);assert.ok(Math.abs(measured.sumSquared[1]-16)<.002);
	assert.equal(birthMeasurement(w).nominalPredictionConfirmed,true);
	assert.equal(timeResidue("19.587500000000002"),1);
	assert.equal(timeResidue(""),null);
	assert.deepEqual(creationInventory({strings:["Part"],times:["0.0125"],rows:[[1,1,0,1,1,1],[1,3,0,1,1,1]]},5).residues,[3]);
	const bad=[...samples];bad[2]=bad[2].replace(/,1$/,",0");
	assert.deepEqual(stepMeasurement({...w,samples:bad.join(" ")},5).unknown,[3]);
	assert.throws(()=>stepMeasurement(w,5,Array(5).fill(.025)),/different PH/);
});

test("the birth witness assigns only a measured, nominal first gravity interval", () => {
	const at = (x, vy, g = 96) => ({ p: [x, 1024, 16384], v: [15, vy, 0], g });
	for (const n of [4, 5, 6, 7]) {
		const witness = { version: 1, signal: "Heartbeat", born: at(0, 0), setupPosts: 0,
			ph0: at(0, 0), ph1: at(n / 16, -n * 96 / 240), preGravity: 96, dt: Math.fround(1 / 60) };
		const measured = birthMeasurement(witness);
		assert.equal(measured.ticks, n);
		assert.equal(measured.horizontalTicks, n);
		assert.equal(birthMeasurement({ ...witness, ph0: at(0, 0, 0) }).ticks, null);
		assert.equal(birthMeasurement({ ...witness, ph1: at(n / 16, -n * 96 / 240, 32) }).ticks, null);
		assert.equal(birthMeasurement({ ...witness, setupPosts: 1 }).ticks, null);
		assert.equal(birthMeasurement({ ...witness, dt: 1 / 120 }).ticks, null);
		assert.equal(birthMeasurement({ ...witness, ph1: at(n / 16, -n * 96 / 240 - .001) }).ticks, null);
	}
	assert.throws(() => birthMeasurement(null), /Incomplete physics birth witness/);
});

test("each r-engine birth phase uses only the native takes measured in that phase", () => {
	const at = (x, vy) => ({ p: [x, 1024, 16384], v: [15, vy, 0], g: 96 });
	function native(ticks, sessionId) {
		const witness = {version:1, signal:"Heartbeat", born:at(0,0), setupPosts:0, ph0:at(0,0),
			ph1:at(ticks / 16,-ticks * 96 / 240), preGravity:96, dt:1/60 };
		return {birth:{...birthMeasurement(witness), clockId:"test-clock", sessionId}};
	}
	const clocks = [native(5,"a"), native(7,"b"), native(5,"c")];
	const yielded = native(4,"setup").birth.witness;
	yielded.born = {...yielded.born, p:[0,1025,16384]};
	yielded.setupPosts = 3;
	const groupWithSetup = phaseGroups([{birth:{...birthMeasurement(yielded), clockId:"test-clock", sessionId:"setup"},
		recordedCreationResidue:1, setupSchedule:[1/60,1/60,1/60]}]).cohorts;
	assert.equal([...groupWithSetup.values()][0].height, 1025);
	const aligned = { coverage: "full", method:"verified 60 Hz", lastGridFrame:2 };
	const group = (ticks, indices) => {
		assert.deepEqual(indices, ticks === 5 ? [0,2] : [1]);
		const quantities = {position:ticks,linear:0,angular:0,rotation:0};
		return { status:ticks === 7 ? "diverged" : "exact", first:ticks === 7 ? {frame:1} : null,
			max:quantities,final:quantities,spread:quantities,alignment:aligned,events:{matched:1,missing:0,extra:0} };
	};
	const clock = n => ({method:"Adaptive",source:"override",birthTicks:n});
	const noCrossPhase = () => assert.fail("cross-phase comparison");
	const compare = (native, requested, effective) => compareBirthPhases(native, requested, effective, group, noCrossPhase, () => aligned);
	const full = compare(clocks,null,clock);
	assert.equal(full.status,"diverged"); assert.equal(full.max.position,7); assert.equal(full.first.birthTicks,7);
	assert.deepEqual(full.first.nativeTakes,[2]); assert.equal(full.events.matched,2);
	assert.deepEqual(full.birthPhase.groups.map(g=>g.sessions),[["a","c"],["b"]]);
	const selected=compare(clocks,5,clock);
	assert.equal(selected.status,"exact");assert.equal(selected.birthPhase.groups[0].status,"exact");assert.deepEqual(selected.birthPhase.excluded,[7]);
	assert.equal(compare(clocks,6,clock).error,"incomplete birth-phase coverage");
	assert.equal(compare(clocks,null,()=>null).first,null);
	assert.equal(compare([clocks[0],{},clocks[2]],null,clock).error,"incomplete birth-phase coverage");
	assert.equal(compare(clocks,5,()=>({method:"Adaptive",source:"default",birthTicks:5})).max.position,null);
	assert.ok(effectivePhase({method:"Fixed",source:"fixed",birthTicks:4},4));
	assert.ok(!effectivePhase({method:"Fixed",source:"fixed",birthTicks:4},6));
});
const row = (frame, x = 0, sign = 1) => `f${frame} cube ${x} 0 0 0 0 0 ${sign} 0 0 0 0 0 0`;
const lines = values => [...values, "PH-END " + values.length].join("\n");
const trace = (values, frames = 2) => parseTrace(lines(values), frames);
const cube = x => [row(0), row(1, x), row(2, x)];

const clocked = (observation, dt) => ({ ...observation, motionClock: dt ? { source: "PostSimulation", dt } : { source: "verified frame clock" } });

test("cold and warm follow native process order and require complete measurements", () => {
	const scene = {...s, hash:"cube", tags:new Set(["chaotic"])};
	const a = clocked(trace(cube(1))), b = clocked(trace(cube(8)));
	const cold = session => ({take:session,order:{ordinal:0,previousSource:null,session}});
	const warm = {take:3,order:{ordinal:1,previousSource:"cube",session:"first"}};
	const score = (actual, takes, clocks) => compareNativeBranches(scene, actual, takes, clocks);
	const native = [a,b,a], clocks = [cold("first"),warm,cold("second")];
	const first = score(a,native,clocks), repeated = score(b,native,clocks);
	assert.equal(first.status,"exact");
	assert.equal(first.branches.matchesB,false);
	assert.equal(first.spread.position,7);
	assert.equal(repeated.status,"diverged");
	assert.equal(repeated.branches.matchesB,true);
	assert.equal(score(a,[a,a],[{},{}]).status,"exact");
	assert.equal(score(b,[a,a],[{},{}]).status,"diverged");
	assert.equal(score(a,[a,b],[{},{}]).error,"branch unconfirmed");
	assert.equal(score(a,[a,b],[cold("first"),warm]).error,"branch unconfirmed");
	assert.equal(score(a,[a],[{}]).error,"branch unconfirmed");
	// Takes that agree through PH1 and split at PH2: r-engine leaving them at PH1 diverged
	// where Roblox repeats itself; r-engine leaving them only at the split stays unconfirmed.
	const path2 = (x1, x2) => clocked(trace([row(0), row(1, x1), row(2, x2)]));
	const splitTakes = [path2(1,1), path2(1,5)];
	const early = score(path2(9,9), splitTakes, [{},{}]);
	assert.equal(early.status,"diverged"); assert.equal(early.first.frame,1);
	assert.equal(early.branches.primary,"before native split"); assert.equal(early.branches.nativeSplitFrame,2);
	assert.equal(score(path2(1,9), splitTakes, [{},{}]).error,"branch unconfirmed");
	assert.equal(score(a,[a,b],[cold("first"),cold("second")]).status,"within-spread");
	assert.equal(score(clocked(trace(cube(20))),[a,b],[cold("first"),cold("second")]).status,"diverged");
	const evidence = nativeBranchEvidence(scene,[a,a],[{},{}]);
	assert.equal(compareNativeBranches(scene,a,[a],[{}],evidence).status,"exact");
	assert.equal(compareNativeBranches(scene,b,[b],[warm],nativeBranchEvidence(scene,native,clocks)).error,"branch unconfirmed");
	assert.equal(score(clocked(trace(cube(1+2**-23))),[a,a],[{},{}]).status,"diverged");
	assert.equal(matchesWarm([repeated.branches,first.branches],false),null);
	assert.equal(matchesWarm([repeated.branches],true),true);
	assert.equal(matchesWarm([first.branches],true),false);
});

test("physical holds must match and unknown or missing witnesses cannot inherit callback time", () => {
	const scene={...s,frames:4}, base=trace([0,1,2,3,4].map(f=>row(f)),4);
	const physical=ticks=>({...base,motionClock:{source:"measured fine steps",ticks,dt:Array(4).fill(1/60)}});
	const a=physical([5,4,0,4]), b=physical([4,4,4,4]);
	const same=compare(scene,a,[a,a]);
	assert.equal(same.status,"exact");assert.equal(same.alignment.commonSeconds,13/240);
	assert.deepEqual(same.alignment.takes[0].physical.heldFrames,[3]);
	const lost=compare(scene,b,[a,a]);
	assert.equal(lost.alignment.coverage,"partial");assert.equal(lost.alignment.lastGridFrame,2);
	assert.equal(lost.alignment.takes[0].physical.assessedThroughPH,2);
	const bad=compare(scene,b,[physical([4,null,4,4])]);
	assert.equal(bad.alignment.lastGridFrame,1);assert.deepEqual(bad.alignment.takes[0].physical.unknownFrames,[2]);
	assert.equal(compare(scene,base,[a]).alignment.lastGridFrame,0);
	assert.equal(compare(scene,b,[a,clocked(base,Array(4).fill(1/60))]).alignment.lastGridFrame,0);
});

test("normal motion and between-take spread share the r-engine clock; exact samples keep their values", () => {
	const scene = { ...s, frames: 4 };
	const sample = xs => trace(xs.map((x, i) => row(i, x)), 4);
	const actual = sample([0,1,2,3,4]);
	const takes = [[0,1.25,2,3,4], [0,0.75,2,3,4]].map(xs =>
		clocked(sample(xs), xs.slice(1).map((x,i) => Math.fround((x-xs[i])/60))));
	const result = compare(scene, actual, takes);
	assert.equal(result.status, "exact");
	assert.equal(result.spread.position, 0);
	assert.equal(result.max.position, 0);
	assert.equal(result.alignment.takes[0].interpolatedSamples, 1);
	assert.equal(result.alignment.coverage, "full");
	const failure = compare(scene, sample([0,1,7,3,4]), takes);
	assert.equal(failure.first.frame, 2);
	assert.deepEqual(failure.first.time.robloxSources[0].sourceFrames, [2,2]);
	const fixed = compare(scene, actual, [clocked(actual), clocked(actual)]);
	assert.equal(fixed.alignment.method, "verified 60 Hz");
	assert.equal(fixed.alignment.takes[0].interpolatedSamples, 0);
	assert.deepEqual(fixed.items, compare(scene, actual, [actual, actual]).items);
});

test("rotation crosses 180 degrees on the short arc and direct knots preserve their sign bits", () => {
	const scene = { ...s, frames: 2 };
	const shape = (degrees, scale) => {
		const a = degrees * Math.PI / 360;
		return [0,0,0, 0,Math.sin(a)*scale,0,Math.cos(a)*scale, 0,0,0,0,0,0];
	};
	const rows = new Map([[0,shape(179,2)], [1,shape(181,-3)], [2,shape(183,1)]]);
	rows.get(1)[0] = -0;
	const tr = { items: new Map([["cube",{ kind: "f", rows }]]), notes: new Map(), events: new Map() };
	const p = prepareTimeComparison(scene.frames, tr, [clocked(tr,[1/30,1/60])]);
	const sampled = p.takes[0].items.get("cube").rows;
	assert.ok(Math.abs(sampled.get(1)[4] - 1) < 1e-14);
	assert.ok(Math.abs(sampled.get(1)[6]) < 1e-14);
	assert.strictEqual(sampled.get(2), rows.get(1));
	assert.equal(Object.is(sampled.get(2)[0], -0), true);
	const rotating = angles => ({ ...tr, items: new Map([["cube",{ kind:"f", rows:new Map(angles.map((a,i)=>[i,shape(a,1)])) }]]) });
	const smallArc = clocked(rotating([0,3.6,4.8]),[1.5/60,0.5/60]);
	assert.equal(compare(scene,rotating([0,2.4,4.8]),[smallArc,smallArc]).status,"exact");
});

test("the first reconstructed ballistic discrepancy identifies both native samples", () => {
	const pose=t=>-196.2*t*t/2;
	const actual=trace([0,1,2].map((f)=>row(f,pose(f/60))));
	const coarse=clocked(trace([0,2,3].map((f,i)=>row(i,pose(f/60)))),[1/30,1/60]);
	const result=compare(s,actual,[coarse,coarse]);
	assert.equal(result.first.frame,1);
	assert.ok(Math.abs(result.max.position-0.02725)<1e-12);
	assert.deepEqual(result.first.time.robloxSources[0],{sourceFrames:[0,1],seconds:[0,1/30],weight:0.5});
});

test("clock quantization preserves direct impulse knots, measured irregular deltas and a short final interval", () => {
	const empty = { items: new Map(), notes: new Map(), events: new Map() };
	const dt = Array(420).fill(0.0166666675);
	dt[1] = 0.0125000011;
	dt[2] = Math.fround(5 / 240);
	const aligned = prepareTimeComparison(420, empty, [clocked(empty, dt)]);
	assert.equal(aligned.summary.commonSeconds, 7);
	assert.equal(aligned.summary.takes[0].interpolatedSamples, 1);
	dt[419] = 3 / 240;
	const short = prepareTimeComparison(420, empty, [clocked(empty, dt)]);
	assert.equal(short.frames, 419);
	assert.equal(short.summary.takes[0].durationSeconds, 419.75 / 60);
	const irregular = prepareTimeComparison(2, empty, [clocked(empty,[0.017,0.016])]);
	assert.equal(irregular.summary.takes[0].durationSeconds, 0.033);
});

test("partial support excludes later movement, roots and discrete events and cannot certify a match", () => {
	const scene = { ...s, frames: 4, tags: new Set(["chaotic"]) };
	const lines = [0,1,2,3,4].map(f => row(f, f > 2 ? 10 : 0));
	const actual = trace([...lines, "f3 late gone", "f4 late gone", "e4 touch floor"], 4);
	const ref = clocked(trace([0,1,2,3,4].map(f => row(f)),4), Array(4).fill(1/120));
	const result = compare(scene, actual, [ref,ref]);
	assert.equal(result.alignment.lastGridFrame, 2);
	assert.equal(result.alignment.rEngine.tailEvents, 1);
	assert.equal(result.items.cube.outcome.rEngine.moved, false);
	assert.equal(result.items.late, undefined);
	assert.deepEqual(result.alignment.rEngine.unassessedItems, ["late"]);
	assert.equal(result.status, "error");
	assert.equal(result.assessedStatus, "exact");
	const unavailable = { ...ref, motionClock: { source: "unavailable" } };
	assert.equal(compare(scene,actual,[unavailable,unavailable]).alignment.lastGridFrame, 0);
	const control = trace(["n0 parts 0"],4);
	assert.equal(compare(scene,control,[clocked(control,Array(4).fill(1/120))]).status, "exact");
	const pastMidpoint = clocked(trace([row(0), "f1 cube gone", "f2 cube gone", "f3 cube gone", "f4 cube gone"],4), Array(4).fill(1/30));
	const transition = prepareTimeComparison(4, actual, [pastMidpoint]);
	assert.equal(transition.summary.takes[0].uncertainLifecycleSamples, 1);
	assert.equal(transition.takes[0].items.get("cube").rows.get(2), null);
});

test("event intervals preserve multiplicity and offsets while notes retain their authored PH", () => {
	const scene = { ...s, frames: 4 };
	const a = trace(["e1 touch floor","e3 touch floor","n1 action yes"],4);
	const b = trace(["e1 touch floor","e2 touch floor","n1 action yes"],4);
	const ref = clocked(b,[1/30,1/60,1/60,1/60]);
	const result = compare(scene,a,[ref,ref]);
	assert.equal(result.status,"within-spread");
	assert.equal(result.events.matched,2);
	assert.deepEqual(result.eventDetails[0].offsetSeconds[0],[-2/60,1/60]);
	assert.deepEqual(result.notes,[]);
	const adjacent = clocked(trace(["e2 touch floor"],4), Array(4).fill(1/60));
	const missed = compare(scene,trace(["e1 touch floor"],4),[adjacent,adjacent]);
	assert.equal(missed.first.field,"event interval (seconds)");
	const omitted = compare(scene,trace(["e3 touch floor","n2 action yes"],4),[ref,ref]);
	assert.equal(omitted.events.missing,1);
	const crossing = clocked(trace(["e2 touch floor"],4),[3/60,2/60,1/60,1/60]);
	const boundary = compare(scene,trace(["e4 touch floor"],4),[crossing,crossing]);
	assert.equal(boundary.events.extra,0);
	assert.equal(boundary.alignment.takes[0].boundaryEvents,1);
	const disjoint = compare(scene,trace(["e1 touch floor"],4),[crossing,crossing]);
	assert.equal(disjoint.events.extra,1);
	assert.deepEqual(disjoint.eventDetails[0].extra,[1]);
	assert.equal(disjoint.status,"diverged");
	const late = compare(scene,trace(["e4 touch floor"],4),[clocked(trace(["e1 touch floor"],4),Array(4).fill(1/60))]);
	assert.equal(late.first.frame,1);
	assert.deepEqual(late.first.sourceFrames,{rEngine:4,roblox:[1]});
	const repeated = clocked(trace(["e1 touch floor","e3 touch floor"],4),[0.75,0.75,2,1.5].map(t=>t/60));
	const best = compare(scene,trace(["e2 touch floor"],4),[repeated,repeated]);
	assert.deepEqual(best.eventDetails[0].missing,[0.75]);
	assert.ok(best.eventDetails[0].offsetSeconds[0][0] <= 0 && best.eventDetails[0].offsetSeconds[0][1] >= 0);
});

test("untimed checkpoints and late registrations remain diagnostics until the clock is known", () => {
	const scene={...s,frames:4}, a=trace(["n0 ok 1","n4 end 8","f4 thing gone"],4);
	const ref={...trace(["n0 ok 1","n4 end 2","h4 thing gone"],4),motionClock:{source:"unavailable"}};
	const result=compare(scene,a,[ref,ref]);
	assert.equal(result.status,"error");
	assert.equal(result.first,null);
	assert.equal(result.notes[0].scope,"authored checkpoint outside shared time");
	assert.deepEqual(result.alignment.unassessedNoteFrames,[4]);
});

test("legacy motion uses only a complete series tied to its own role, clock and original aggregate", () => {
	const record = { trace:0, timing:{ from:1, wall:12, simulated:9 } };
	const timed = { role:"server", clock:"normal", timing:{ ...record.timing, series:[[1,10,1/60],[2,11,1/60]] } };
	const truth = { columns:[], traces:[{items:[],events:[],notes:[]}], takes:[{server:record}], timingTakes:[{server:timed}] };
	assert.equal(decode(s,truth,"server")[0].motionClock.source, "matched motion timing");
	for (const changed of [{role:"client"}, {clock:"frame"}, {timing:{...timed.timing,wall:13}}, {timing:{...timed.timing,series:[[2,11,1/60]]}}]) {
		assert.equal(decode(s,{...truth,timingTakes:[{server:{...timed,...changed}}]},"server")[0].motionClock.source, "unavailable");
	}
	const ambiguous = { ...timed, timing:{...timed.timing,series:[[1,10,1/30],[2,11,1/30]]} };
	assert.equal(decode(s,{...truth,timingTakes:[{server:timed},{server:ambiguous}]},"server")[0].motionClock.source, "unavailable");
	assert.throws(() => decode(s,{...truth,columns:[1/30],takes:[{server:{...record,clock:"frame",cadence:{dtColumn:0}}}]},"server"),/conflicts/);
});

test("short-lived bodies between two r-engine samples cannot certify a match", () => {
	const scene={...s,frames:4}, actual=trace([1,2,3,4].map(f=>"f"+f+" cube gone"),4);
	const native=clocked(trace([row(1),"f2 cube gone","f3 cube gone","f4 cube gone"],4),[0.25,0.25,0.5,3].map(f=>f/60));
	const result=compare(scene,actual,[native,native]);
	assert.equal(result.status,"error");
	assert.deepEqual(result.alignment.takes[0].unsampledRuns,[["cube",1,1,"present"]]);
});

test("r-engine timings use one worker and retain observed ratios when host load prevents comparison", () => {
	const previous = process.env.RAYON_NUM_THREADS;
	try {
		process.env.RAYON_NUM_THREADS = "4";
		const { value, host } = measureREngine(() => process.env.RAYON_NUM_THREADS);
		assert.equal(value, "1");
		assert.equal(host.workers, 1);
		assert.ok(host.schedulerStart.mode && host.schedulerEnd.mode);
		assert.equal(process.env.RAYON_NUM_THREADS, "4");
		assert.throws(() => measureREngine(() => { throw new Error("failed timing"); }), /failed timing/);
		assert.equal(process.env.RAYON_NUM_THREADS, "4");
	} finally {
		if (previous === undefined) delete process.env.RAYON_NUM_THREADS;
		else process.env.RAYON_NUM_THREADS = previous;
	}
	const sample = (cpuBusyPercent, mode = "active") => ({ host: { workers: 1, cpuBusyPercent,
		schedulerStart: { mode, interacting: true }, schedulerEnd: { mode, interacting: false } } });
	const clean = qualifyTiming({ ratio: 0.25 }, timingHost([sample(32), sample(74.99)]));
	const busy = qualifyTiming({ ratio: 123.4 }, timingHost([sample(19), sample(75)]));
	assert.equal(clean.ratio, 0.25);
	assert.deepEqual(clean.host.cpuBusyRange, [32, 74.99]);
	assert.equal(busy.ratio, null);
	assert.equal(busy.observedRatio, 123.4);
	assert.equal(timingFlag(busy), "High host load (75% CPU)");
	assert.equal(timingHost([sample(null)]).status, "unrecorded");
	assert.equal(timingHost([sample(15, "unknown")]).status, "unrecorded");
	// On a reserved core the core decides, whatever the host load.
	const onLane = quiet => ({ host: { ...sample(100).host, clock: { ghz: 4.5, referenceGhz: 5, scale: 0.9 }, lane: { reserved: true, quiet, run: "24",
		runInterruptPct: quiet ? 0.1 : 3.2, siblingBusyPct: 0.4, coreGhz: { run: 4.5 } } } });
	// 100 ms at 4.5 GHz is the work of 90 ms at the 5 GHz reference clock. The measured time stays the time; the
	// restated one goes beside it, and only when every run has a clock reading.
	const timed = host => ({ wall: { server: 100 }, simulated: 1, host });
	assert.ok(Math.abs(atReferenceClock([timed(onLane(true).host), timed(onLane(true).host)], t => t.wall.server / t.simulated) - 90) < 1e-9);
	assert.equal(atReferenceClock([timed(onLane(true).host), timed(sample(20).host)], t => t.wall.server), null);
	assert.equal(atReferenceClock([], t => t.wall.server), null);
	assert.deepEqual(timingHost([onLane(true)]).lane.clockGhz, [4.5, 4.5]);
	const clockless = timingHost([onLane(true), { host: { ...onLane(true).host, clock: undefined } }]);
	assert.equal(clockless.status, "comparable", "a measured time needs no clock reading");
	assert.equal(clockless.lane.clockGhz, null);
	assert.equal(qualifyTiming({ ratio: 0.5 }, timingHost([onLane(true), onLane(true)])).ratio, 0.5);
	const laneBusy = qualifyTiming({ ratio: 0.5 }, timingHost([onLane(true), onLane(false)]));
	assert.equal(laneBusy.ratio, null);
	assert.equal(timingFlag(laneBusy), "Reserved core not quiet (3.2% interrupts, 0.4% other work on its sibling)");
	assert.equal(timingHost([onLane(true), sample(100)]).status, "heavy-load");
	const loose = { host: { ...sample(100).host, lane: { reserved: false, quiet: true } } };
	const unreserved = qualifyTiming({ratio:0.25}, timingHost([sample(32), loose], true));
	assert.equal(unreserved.ratio, null);
	assert.equal(unreserved.observedRatio, 0.25);
	assert.equal(timingFlag(unreserved), "Timing lane not reserved");
	assert.equal(timingFlag(qualifyTiming({ ratio: 1 }, timingHost([loose]))), "High host load (100% CPU, timing lane not reserved)");
	const old = storedTiming({ ratio: 51, bySide: { client: { ratio: 51, cohorts: [{ ratio: 63 }] } } });
	assert.equal(old.ratio, null);
	assert.equal(old.bySide.client.cohorts[0].observedRatio, 63);
	assert.equal(old.bySide.client.cohorts[0].ratio, null);
	assert.equal(storedTiming(busy), busy);
	const report = markdown({ totals: { exact: 3, diverged: 0, "within-spread": 0, error: 0 },
		rows: [clean, busy, old].map((perf, i) => ({ name: "test/" + i, status: "exact", perf })) });
	assert.match(report, /1 comparable single-worker timing/);
	assert.match(report, /High host load \(75% CPU\)/);
	assert.match(report, /Host conditions unavailable/);
	assert.doesNotMatch(report, /123\.4|\b51\b|\b63\b/);
});

test("a coverage matrix cell holding a backslash and a pipe stays one Markdown table cell", async () => {
	const { markdown: coverageMarkdown } = await import("./coverage-matrix.mjs");
	const label = "a\\|b\\";
	const matrix = { summary: { scenes: 1, covered: 0, graded: 1, withExact: 0, zero: 0, thin: 1, parked: 0 }, scenes: ["test/cube"],
		cells: [{ group: "Shapes", cell: label, level: "thin", legacy: false, scenes: [0], targeted: 1, exact: 0, matched: 0 }] };
	const row = coverageMarkdown(matrix, "board.json").split("\n").find((l) => l.startsWith("| a"));
	// (GFM splits a row at every pipe that is not the second half of a backslash pair)
	const cells = row.slice(1, -1).match(/(?:\\.|[^|\\])+/g).map((c) => c.trim().replace(/\\(.)/g, "$1"));
	assert.equal(cells.length, 7);
	assert.equal(cells[0], label);
	assert.equal(cells[6], "test/cube");
});

test("cluster and paired-board cells holding a backslash and a pipe stay one Markdown table cell", () => {
	const value = "a\\|b\\";
	const split = (line) => line.slice(1, -1).match(/(?:\\.|[^|\\])+/g).map((c) => c.trim().replace(/\\(.)/g, "$1"));

	const { clusters } = clusterBoard([{ name: "drop/a", context: "server", status: "diverged", max: { position: 1 },
		first: { side: "server", frame: 1, label: value, field: "vy", rEngine: 1, roblox: [2] } }]);
	const md = clustersMarkdown({ file: "board/scoreboard.json", board: { solver: "nextgen" }, clusters, metrics: boardMetrics([]) });
	const clustered = split(md.split("\n").find((l) => l.startsWith("| S1 ")));
	assert.equal(clustered.length, 8);
	assert.equal(clustered[3], value + " 1");

	const paired = split(scenarioLine({ name: "test/cube", legacy: { status: "exact", reason: null },
		nextgen: { status: "error", reason: value + "\nstack", matchesBranchB: null } }));
	assert.deepEqual(paired, ["test/cube", "exact", value, "—"]);
});

test("a configured scheduler reports both ends of a run and rejects a stale status", t => {
	const file = path.resolve("test-scheduler-status.json");
	const read = fs.readFileSync.bind(fs), stat = fs.statSync.bind(fs);
	let state = { mode: "active", interacting: true }, updated = Date.now();
	t.mock.method(fs, "statSync", (f, ...args) => f === file ? { mtimeMs: updated } : stat(f, ...args));
	t.mock.method(fs, "readFileSync", (f, ...args) => f === file ? JSON.stringify(state) : read(f, ...args));
	const previous = process.env.R_ENGINE_PHYSICS_HOST_STATUS;
	process.env.R_ENGINE_PHYSICS_HOST_STATUS = file;
	try {
		const { host } = measureREngine(() => { state = { mode: "idle", interacting: false }; });
		assert.deepEqual(host.schedulerStart, { mode: "active", interacting: true });
		assert.deepEqual(host.schedulerEnd, { mode: "idle", interacting: false });
		assert.deepEqual(timingHost([{ host }]).schedulerModes, ["active", "idle"]);
		updated -= 60_000;
		assert.equal(measureREngine(() => {}).host.schedulerStart.mode, "unknown");
	} finally {
		if (previous === undefined) delete process.env.R_ENGINE_PHYSICS_HOST_STATUS;
		else process.env.R_ENGINE_PHYSICS_HOST_STATUS = previous;
	}
});

test("positive and negative zero retain their signs in constant and changing trace columns", () => {
	const scene = { ...s, frames: 5 };
	const captures = [["0", "-0", "-0", "-0", "0", "-0"], ["-0", "0", "0", "0", "-0", "0"]].map(values => {
		const samples = values.flatMap((x, i) => [
			row(i, x), row(i, "-0").replace("cube", "constant-negative"), row(i).replace("cube", "constant-positive"),
		]);
		return { studio, hash: s.hash, preludeHash, sides: { server: lines([...samples, "n1 label __r_engine_negative_zero__"]) } };
	});
	const original = fixture(scene, captures);
	const stored = expandFixture(JSON.parse(serializeFixture(original)));
	assert.deepStrictEqual(stored, original);
	for (const [i, take] of decode(scene, stored, "server").entries()) {
		const measured = parseTrace(captures[i].sides.server, scene.frames);
		for (const [name, item] of measured.items) assert.deepStrictEqual([...take.items.get(name).rows], [...item.rows]);
		assert.deepStrictEqual(take.notes, measured.notes);
	}
	// Takes whose creation tables share strings and rows store each list once and expand to the same tables.
	const table = (time, rows = [[1,1,0,1,1,2],[1,3,0,1,1,2]]) => [["Part", "Floor"], [time], rows];
	const tables = [table("1.5"), table("2.5"), table("3.5", [[1,1,0,1,1,2]])];
	const takes = [...original.takes, original.takes[0]];
	const withCreation = { ...original, takes: takes.map((take, i) => ({ ...take, server: { ...take.server, creation: { allocations: 2, table: tables[i] } } })) };
	const shared = JSON.parse(serializeFixture(withCreation));
	assert.equal(shared.creationParts.length, 3);
	assert.deepStrictEqual(shared.takes.map(t => t.server.creation.table), [[0, ["1.5"], 1], [0, ["2.5"], 1], [0, ["3.5"], 2]]);
	assert.deepStrictEqual(expandFixture(shared), withCreation);
	assert.throws(() => expandFixture({ ...shared, creationParts: [["Part"]] }), /shared creation table index/);
});

test("the version reader identifies the selected executable and rejects a different build", () => {
	assert.equal(readPeFileVersion(import.meta.filename), null);
	if (process.platform !== "win32") return;
	const nodeVersion = readPeFileVersion(process.execPath);
	assert.match(nodeVersion, /^\d+\.\d+\.\d+/);
	assert.notEqual(nodeVersion, studio);
	assert.throws(() => attestStudio(process.execPath), error => error.message.includes(nodeVersion));
});

test("restoring signed zeros requires the original take order, event payloads and role", () => {
	const raw = (x, note = "0") => ({ studio, hash: s.hash, preludeHash,
		sides: { server: lines([...cube(x), "n1 value " + note, "e1 touched " + note]) } });
	const prior = fixture(s, [raw(0), raw(2)]);
	const signed = fixture(s, [raw("-0"), raw(2)]);
	assert.equal(matchingRecording(s, prior, [signed]), signed);
	const legacy = structuredClone(prior);
	for (const take of legacy.takes) { delete take.server.clock; delete take.server.role; }
	assert.equal(matchingRecording(s, legacy, [signed]), signed);
	assert.equal(matchingRecording(s, signed, [signed]), null);
	assert.throws(() => matchingRecording(s, prior, [prior, signed]), /more than one raw/);
	for (const raws of [[raw(2), raw(0)], [raw(1), raw(2)], [raw(0, "-0"), raw(2)],
		[{ ...raw(0), roles: { server: "another role" } }, raw(2)]])
		assert.throws(() => matchingRecording(s, prior, [fixture(s, raws)]), /no raw take set/);
});

test("restoring a legacy timing aggregate checks the separately saved PH frames", () => {
	const raw = { studio, hash: s.hash, preludeHash, sides: { server: lines([
		...cube(0), "PH-PERF 1 0.001 0.016 unavailable", "PH-PERF 2 0.002 0.017 unavailable",
	]) + "\nPH-TIME 0.003 0.033 2" } };
	const measured = fixture(s, [raw, raw]);
	const old = structuredClone(measured);
	old.timingTakes = structuredClone(timingTakes(old));
	for (const take of old.takes) delete take.server.timing.series;
	assert.equal(matchingRecording(s, old, [measured]), null);
	const different = structuredClone(measured);
	different.takes[0].server.timing.series[0][1]++;
	assert.throws(() => matchingRecording(s, old, [different]), /no raw take set/);
});

test("complete frames, finite values and a counted footer are required", () => {
	assert.throws(() => parseTrace(row(0), 2), /footer/);
	assert.throws(() => trace([row(0), row(2)]), /missing/);
	assert.throws(() => trace([row(0), row(0), row(2)]), /duplicate/);
	assert.throws(() => trace([row(0), row(1).replace("0 0", "nan 0"), row(2)]), /finite/);
	assert.throws(() => trace(["PH-PERF 1 0.001 0.016 unavailable", ...cube(1)]), /performance/);
});

test("float rounding, quaternion sign, spread and the first divergent quantity", () => {
	const a = trace(cube(1)), b = trace(cube(3));
	assert.equal(compare(s, trace([row(0), row(1, 1 + 2 ** -23, -1), row(2, 1)]), [a,a]).status, "exact");
	assert.equal(compare(s, trace(cube(2)), [a,b]).status, "within-spread");
	const result = compare(s, trace(cube(4)), [a,b]);
	assert.equal(result.status, "diverged");
	assert.equal(result.first.frame, 1);
	assert.equal(result.items.cube.max.position, 3);
	assert.equal(result.items.cube.final.position, 3);
	assert.equal(result.items.cube.spread.position, 2);
});

test("component peaks keep the signed excess and the ordered Studio values at that frame", () => {
	const a = trace([row(0), row(1, 100), row(2, 1)]);
	const b = trace([row(0), row(1, -100), row(2, 2)]);
	const actual = trace([row(0), row(1, 101), row(2, -2)]);
	const item = compare(s, actual, [a,b]).items.cube;
	assert.deepEqual(item.componentExcess, { px: { frame: 2, component: "px", excess: -3, rEngine: -2, roblox: [1, 2] } });
	assert.deepEqual(compare(s, a, [a,b]).items.cube.componentExcess, {});
});

test("untagged towers compare the observed classes and count toppled and standing takes", () => {
	const scene = { ...s, frames: 3 };
	function tower(y, detour = 0) {
		const samples = [];
		for (let f = 0; f <= 3; f++) {
			samples.push(`f${f} base 0 1 0 0 0 0 1 0 0 0 0 0 0`);
			samples.push(`f${f} crown ${f === 1 ? detour : 0} ${f === 0 ? 19 : y} 0 0 0 0 1 0 0 0 0 0 0`);
		}
		return trace([...samples, "n3 base-height 1", "n3 top-height " + y], scene.frames);
	}
	const refs = [tower(1), tower(18.4), tower(18.6)];
	const r = compare(scene, tower(18.5, 90), refs);
	assert.equal(r.status, "within-spread");
	assert.equal(r.items.crown.trajectoryFirstFrame, 1);
	assert.equal(r.outcomeDistribution.rEngineClass, "standing");
	assert.deepEqual(r.outcomeDistribution.classes.map(c => [c.label,c.takes]), [["toppled",[1]],["standing",[2,3]]]);
	assert.equal(r.outcomeDistribution.targetTakes, 21);
	assert.equal(r.outcomeDistribution.needsMoreTakes, true);
	assert.equal(compare(scene, tower(9), refs).status, "diverged");
});

test("outcome scoring rejects an unobserved combination and handles different paths to one endpoint", () => {
	function bodies(x,y) {
		const first = [row(0), row(1,x), row(2,x)], second = [row(0),row(1,y),row(2,y)];
		return trace([...first, ...second.map(v => v.replace("cube", "other"))]);
	}
	const split = compare(s, bodies(10,10), [bodies(0,10), bodies(10,0)]);
	assert.equal(split.status, "diverged");
	assert.equal(split.outcomeDistribution.rEngineClass, null);
	const path = x => trace([row(0), row(1,x), row(2,0)]);
	const end = compare(s, path(6), [path(-8),path(8)]);
	assert.equal(end.status, "exact");
	assert.equal(end.outcomeDistribution.reason, "trajectory spread");
	assert.equal(end.outcomeDistribution.matchesObservedOutcomes, true);
	assert.equal(compare(s, path(6), [path(0),path(0)]).status, "diverged");
});

test("events preserve multiplicity and align an omitted early firing", () => {
	const part = cube(0);
	const a = trace([...part, "e0 touch floor", "e2 touch floor"]);
	const b = trace([...part, "e2 touch floor", "e2 touch wall"]);
	const result = compare(s, b, [a,a]);
	assert.deepEqual(result.events, { matched: 1, missing: 1, extra: 1 });
	assert.equal(result.first.frame, 0);
	assert.deepEqual(result.eventDetails.find(e => e.value === "floor").offsets, [0]);
	const mid = trace([...part, "e1 touch floor"]);
	assert.equal(compare(s, mid, [trace([...part, "e0 touch floor"]), trace([...part, "e2 touch floor"])]).status, "within-spread");
	const clock = dt => trace([...part, "e1 clock 1 " + dt]);
	assert.equal(compare(s, clock(0.016), [clock(0.015), clock(0.017)]).status, "within-spread");
	assert.equal(compare(s, clock(0.018), [clock(0.015), clock(0.017)]).first.field, "event payload");
});

test("same-frame events compare as a multiset only where Roblox's takes disagree on their order", () => {
	const ended = (...ids) => trace([...cube(0), ...ids.map(id => `e2 ended ${id}`)]);
	const varied = [ended(1, 2, 6), ended(6, 1, 2)];
	const any = compare(s, ended(2, 6, 1), varied);
	assert.notEqual(any.status, "diverged");
	assert.deepEqual(any.events, { matched: 3, missing: 0, extra: 0 });
	const other = compare(s, ended(2, 6, 7), varied);
	assert.equal(other.status, "diverged");
	assert.equal(other.first.field, "event payload");
	const fixed = compare(s, ended(1, 2, 6), [ended(6, 1, 2), ended(6, 1, 2)]);
	assert.equal(fixed.status, "diverged");
	assert.equal(fixed.first.field, "event payload");
});

test("a missing note, extra part or humanoid state difference cannot pass", () => {
	const a = trace([...cube(0), "n1 grounded true"]);
	assert.equal(compare(s, trace(cube(0)), [a,a]).status, "diverged");
	const h = value => trace([0,1,2].map(n => `h${n} rig ${value} Air 0 0 0 false`));
	assert.equal(compare(s, h("Jumping"), [h("Running"),h("Running")]).first.field, "humanoid");
	assert.equal(compare(s, trace(cube(0)), [h("Running"),h("Running")]).status, "diverged");
	const control = ["n0 control ready"];
	const notes = compare(s, trace([...control, "n1 value 4"]), [trace(control), trace([...control, "n1 value 2"])]);
	assert.equal(notes.max.position, null);
	assert.deepEqual(notes.first.roblox, [null, "2"]);
});

test("chaotic scenes compare movement, final positions, settling and speed statistics", () => {
	const scene = { ...s, frames: 8, tags: new Set(["chaotic"]) };
	const path = (x, last = 0) => trace(Array.from({ length: 9 }, (_, i) => row(i, i === 1 ? x : i === 8 ? last : 0)), 8);
	const a = path(1);
	const sameOutcome = compare(scene, path(-1), [a,a]);
	assert.equal(sameOutcome.status, "exact");
	assert.equal(sameOutcome.items.cube.firstFrame, null);
	assert.equal(sameOutcome.items.cube.trajectoryFirstFrame, 1);
	assert.equal(compare(scene, path(0), [a,a]).status, "diverged");
	assert.equal(compare(scene, path(-1, 2), [a,a]).first.frame, 8);
	const gone = x => trace([row(0), row(1, x), ...Array.from({ length: 7 }, (_, i) => `f${i + 2} cube gone`)], 8);
	const differentMovement = compare(scene, gone(2), [gone(0),gone(0)]);
	assert.equal(differentMovement.first.field, "moved");
	assert.equal(differentMovement.items.cube.firstFrame, 8);
});

test("compact fixtures round trip distinct takes, disappearances, late traces and events", () => {
	const a = [...cube(1), "f1 late gone", "f2 late gone", "n2 result true", "e1 touch floor"];
	const b = [...cube(2), "f1 late gone", "f2 late gone", "n2 result false"];
	const raw = arr => ({ studio, preludeHash, hash: s.hash, sides: { server: lines(arr) } });
	const data = fixture(s, [raw(a),raw(b),raw(a)]);
	assert.equal(data.traces.length, 2);
	const [first, second] = decode(s, JSON.parse(JSON.stringify(data)), "server");
	for (const [original, stored] of [[trace(a),first], [trace(b),second]]) {
		for (const key of ["items","events","notes"]) assert.deepEqual(stored[key], original[key]);
	}
	assert.throws(() => fixture(s, [raw(a), {...raw(b), hash:"old"}]), /keys differ/);
	const large = { ...data, columns: [...data.columns, Array.from({ length: 24000 }, (_, i) => i), "Running"] };
	const saved = JSON.parse(serializeFixture(large));
	assert.equal(saved.columns.at(-1), "Running");
	assert.equal(saved.columns.at(-2), null);
	assert.deepEqual(expandFixture(saved), large);
	assert.throws(() => expandFixture({ ...saved, columns: [] }), /numeric truth/);
});

test("CI protects earlier matches and rejects a failed capture of a known gap", () => {
	const known = { matched: ["flight"], gaps: { drop: "contact" } };
	assert.equal(regression({ name: "flight", status: "diverged" }, known, false), true);
	assert.equal(regression({ name: "drop", status: "error", error: "stale truth" }, known, true), true);
	assert.equal(regression({ name: "drop", status: "diverged" }, known, true), false);
	assert.equal(regression({ name: "new", status: "diverged" }, known, true), false);
	assert.equal(regression({ name: "scored", status: "diverged" }, known, true, true), true);
	assert.equal(regression({ name: "new", status: "error", error: "stale truth" }, known, true), true);
	assert.equal(regression({ name: "new", status: "diverged" }, known, false), false);
});

test("refreshing the full scoreboard protects previous matches and promotes fixed gaps", () => {
	const known = { matched: ["old"], gaps: { fixed: "old difference", missing: "known gap" } };
	const first = { side: "server", label: "box", frame: 2, field: "rotation" };
	const previous = { rows: [{ name: "prior", status: "exact" }] };
	const rows = [{ name: "old", status: "diverged", first }, { name: "prior", status: "error" },
		{ name: "fixed", status: "within-spread" }, { name: "missing", status: "error" },
		{ name: "fresh", status: "diverged", first }];
	const next = updateKnown(known, previous, rows);
	assert.deepEqual(next, { matched: ["fixed", "old", "prior"], gaps: { fresh: "server box differs at frame 2 (rotation).", missing: "known gap" } });
	assert.equal(regression(rows[0], next, true), true);
});

test("the native timing window excludes setup and settling, and counts skipped steps", () => {
	const tagged = { ...s, tags: new Set(["perf"]) };
	assert.deepEqual(timingSelection([s, tagged], true), [s, tagged]);
	assert.deepEqual(timingSelection([s, tagged], false), [tagged]);
	const untimed = { hash: s.hash, preludeHash, studio, sides: { server: lines(cube(0)) } };
	assert.equal(timingTakes(fixture(s, [untimed, untimed])).length, 0);
	const timed = { ...untimed, mode: "timing", clock: "normal", roles: { server: "server" },
		cadence: { server: { dt: [0.016,0.017], wall: [0,0.020] } }, sides: { server: lines([
			...cube(0), "PH-PERF 1 0.001 0.016 unavailable", "PH-PERF 2 0.002 0.017 unavailable",
		]) + "\nPH-TIME 0.003 0.033 2" } };
	const kept = timingTakes(fixture(s, [timed, timed]));
	assert.equal(kept.length, 2);
	assert.equal(kept[0].server.clock, "normal");
	assert.equal(kept[0].server.timing.simulated, 0.033);
	assert.deepEqual(kept[0].server.timing.series, [[1,1_000_000,0.016],[2,2_000_000,0.017]]);
	const scene = { ...s, frames: 4, perfFrom: 3 };
	const summary = { fps: 60, output: [
		{ kind: "print", message: "PH-FRAME 3", time: 24 / 60 }, { kind: "print", message: "PH-FRAME 4", time: 25 / 60 },
	], physicsTiming: { frames: [22,23,24,25].map(frame => ({ frame, dt: 1 / 60, wallNs: frame, skipped: frame === 23 })) } };
	const sample = timingWindow(scene, summary);
	assert.deepEqual([sample.first, sample.last, sample.frames, sample.skipped], [23,24,2,1]);
	assert.deepEqual(sample.series, [[3,23,1/60],[4,24,1/60]]);
	assert.equal(sample.wall.server, 47 / 1e6);
	assert.equal(sample.simulated, 2 / 60);
	const paired = { ...summary, output: [
		{ kind: "print", side: "server", message: "PH-FRAME 3", time: 23 / 60 },
		{ kind: "print", side: "server", message: "PH-FRAME 4", time: 24 / 60 },
		...summary.output.map(e => ({ ...e, side: "client" })),
	] };
	const loop = { ...scene, context: "loopback" };
	assert.equal(timingWindow(loop, paired, "client").wall.client, 47 / 1e6);
	assert.equal(timingWindow(loop, paired, "server").wall.server, 45 / 1e6);
	summary.physicsTiming.frames.splice(1,1);
	assert.throws(() => timingWindow(scene, summary), /incomplete/);
	const captured = lines(["n0 control 0", "PH-PERF 3 0.001 0.016 0.001 0 0 60", "PH-PERF 4 0.001 0.016 0.001 0 1 60"]) + "\nPH-TIME 0.002 0.032 2";
	assert.equal(parseTrace(captured, 4, 3).timing.from, 3);
	assert.throws(() => parseTrace(captured, 4, 1));
});

test("cohorts align by PH frame and normalize each measured window by its own simulated time", () => {
	assert.deepEqual(cohortRanges("rest@2-3,6-8", 2, 8), [
		{ label: "rest", first: 2, last: 3 }, { label: "6-8", first: 6, last: 8 },
	]);
	for (const bad of ["1-2,2-3", "0-2", "7-9", "2-1"])
		assert.throws(() => cohortRanges(bad, 1, 8), /cohorts/);
	const series = [[1,9_000_000,0.10],[2,1_000_000,0.02],[3,2_000_000,0.03]];
	assert.deepEqual(windowRate(series, 2, 3), { wallNs: 3_000_000, dt: 0.05, msPerSecond: 60 });
	assert.throws(() => windowRate(series, 2, 4), /missing PH timing/);
	assert.throws(() => windowRate([[2,1,0],[3,1,0.01]], 2, 3), /invalid timing/);
});

test("stored timing triples round trip without pose columns and reject a broken window", () => {
	const series = Array.from({ length: 240 }, (_, i) => [51+i, 300+(i%17)*100, 0.0166666675]);
	const take = { server: { timing: { frames: 240, from: 51, series } } };
	const raw = { format: 1, columns: [], takes: [take, take], timingTakes: [take, take] };
	const disk = JSON.parse(serializeFixture(raw));
	assert.equal(typeof disk.timingSeries, "string");
	assert.deepEqual(expandFixture(disk), raw);
	disk.takes[0].server.timing.from = 50;
	assert.throws(() => expandFixture(disk), /invalid packed PH/);
});

test("shared captures keep every PostSimulation delta and identify a slow take", () => {
	const atLimit = frameCadence("0.0166666675,0 0.0333333351,0.05", 2);
	assert.deepEqual(atLimit.dt, [0.0166666675, 0.0333333351]);
	assert.equal(atLimit.slow, null);
	assert.equal(frameCadence("0.0375000015,0.03", 1).slow.frame, 1);
	assert.equal(frameCadence("0.0166666675,0.051", 1).slow.frame, 1);
	assert.throws(() => frameCadence("0.016,0.016", 2), /deltas/);
	assert.throws(() => frameCadence("nan,0.016", 1), /invalid/);
	assert.throws(() => frameCadence("0.016,", 1), /invalid/);
});

test("the spinning seed compares complete states at the same physical time on both clocks", () => {
	const take = (positions, lastY = 0) => ({ sides: { client: lines(positions.map((x, i) =>
		`f${i} Cube ${x} ${i === positions.length - 1 ? lastY : 0} 0 0 0 0 1 6 0 0 0 6 0`)) } });
	const fixed = take([0,1,2,3]);
	assert.deepEqual(seedClockComparison(3, take([0,2,2,3]), fixed), { distinctTimes: 2, sameFrame: 2, differences: [] });
	assert.deepEqual(seedClockComparison(3, take([0,2,2,3], 1), fixed).differences,
		[{ normalFrame: 3, fixedFrame: 3, fields: ["py"] }]);
});

test("the recorder skips repeated Heartbeats on each role's own game clock", t => {
	const script = `local workspace, signal = {}, {}
local game = {GetService = function() return {Heartbeat = signal} end}
${heartbeatWait}
local function check(events)
	local index = 0
	function signal:Wait()
		index += 1
		local event = events[index]
		workspace.DistributedGameTime = event[1]
		return event[2]
	end
	local previous
	for i, dt in {0.0166667, 0.0166666, 0.0166667} do
		local beat, now = waitHeartbeat(previous)
		assert(beat == dt and now == i / 60)
		previous = now
	end
	assert(index == #events)
end
check({{0, 0}, {1/60, .0166667}, {1/60, 0}, {1/60, .0166667}, {2/60, .0166666}, {3/60, .0166667}})
check({{1/60, .0166667}, {2/60, .0166666}, {2/60, 0}, {3/60, .0166667}})`;
	const exe = process.env.R_ENGINE_BIN || path.join(here, "../../target/release", process.platform === "win32" ? "r-engine.exe" : "r-engine");
	let run;
	if (fs.existsSync(exe)) {
		const dir = fs.mkdtempSync(path.join(os.tmpdir(), "r-engine-heartbeat-"));
		const file = path.join(dir, "clock.luau");
		try {
			fs.writeFileSync(file, script);
			run = spawnSync(exe, ["lune", file], { encoding: "utf8" });
		} finally {
			fs.rmSync(file, { force: true });
			fs.rmdirSync(dir);
		}
	} else {
		run = spawnSync("lune", ["run", "-"], { input: script, encoding: "utf8" });
		if (run.error?.code === "ENOENT") return t.skip("set R_ENGINE_BIN to a built r-engine or install Lune");
	}
	assert.ifError(run.error);
	assert.equal(run.status, 0, run.stderr || run.stdout);
});

test("the frame clock checks Heartbeat, cumulative physics time and gravity substeps independently", () => {
	function witness(substeps) {
		const gravity = 196.2, frames = [];
		let x = 0, y = 100, vy = 3;
		for (let i = 0; i < 16; i++) {
			for (let tick = 0; tick < substeps; tick++) {
				vy -= gravity / (60 * substeps);
				x += 6 / (60 * substeps);
				y += vy / (60 * substeps);
			}
			frames.push([1/60, 1/60, Math.fround(x), Math.fround(y), Math.fround(vy)]);
		}
		return { gravity, frames };
	}
	const normal = witness(4), different = witness(1);
	assert.equal(witnessSteps(normal).fixed, 13);
	assert.equal(witnessSteps(different).fixed, 13);
	assert.equal(sameGravitySteps(normal, normal), true);
	assert.equal(sameGravitySteps(normal, different), false);
	const rounded = witness(4);
	rounded.startTime = 20;
	for (const [i, row] of rounded.frames.entries()) {
		row[0] = i % 2 ? .0166667 : .0166666;
		row[1] = i % 2 ? .0166666 : .0166667;
		row.push(rounded.startTime + (i + 1) / 60);
	}
	assert.equal(witnessSteps(rounded).fixed, 13);
	assert.ok(isFrameDelta(1/60 - 1e-6));
	assert.ok(isFrameDelta(1/60 + 1e-6));
	assert.ok(!isFrameDelta(1/60 - 1.01e-6));
	assert.ok(!isFrameDelta(1/60 + 1.01e-6));
	rounded.frames[8][5] = rounded.frames[7][5];
	assert.equal(witnessSteps(rounded).fixed, 0);
	different.frames[5][1] = 0.025;
	assert.deepEqual(witnessSteps(different), { intervals: 13, fixed: 12, longest: 10, wrongDisplacement: 0 });
});

test("a missed native tick stops the active job and a split leader-log record is detected", async () => {
	const root = fs.mkdtempSync(path.join(os.tmpdir(),"r-engine-physics-live-clock-"));
	const file = path.join(root,"frames.csv"), stopped = path.join(root,"stop.json");
	try {
		const scan = followFrameClock(file);
		assert.equal(scan(),null);
		fs.writeFileSync(file,"0\n".repeat(4093) + "lockst");
		assert.equal(scan(),null);
		fs.appendFileSync(file,"ep_late,411,30000,0\r\n");
		assert.equal(scan().clockLost,"lockstep_late,411,30000,0");
		fs.writeFileSync(file,"scale,arm,-1\n");
		const peer = [
			'const fs = require("node:fs"), lines = require("node:readline").createInterface({input:process.stdin});',
			'console.log(JSON.stringify({type:"ready"}));',
			'lines.on("line", line => {',
			' const r = JSON.parse(line);',
			' if (r.stop) { fs.writeFileSync(process.argv[2],line); console.log(JSON.stringify({type:"stopped",success:true})); lines.close(); process.stdin.destroy(); return; }',
			' fs.appendFileSync(process.argv[1],"clock_overrun,72\\n");',
			' setTimeout(()=>console.log(JSON.stringify({type:"error",client:1,message:"worker did not stop the job"})),15000).unref();',
			'});',
		].join("\n");
		const sim = session(process.execPath,["-e",peer,file,stopped],root);
		try {
			await sim.ready;
			await assert.rejects(sim.run(1,"record"), e => e.clockLost === "clock_overrun,72" && e.sessionLost === true);
		} finally {
			await assert.rejects(sim.close(), e => e.clockLost === "clock_overrun,72");
		}
		assert.deepEqual(JSON.parse(fs.readFileSync(stopped,"utf8")),{stop:true});
	} finally {
		for (const f of [file,stopped]) if (fs.existsSync(f)) fs.unlinkSync(f);
		fs.rmdirSync(root);
	}
});

test("accepted takes resume across healthy sessions and native 623 without duplicating a take or admitting partial output", async () => {
	const root = fs.mkdtempSync(path.join(os.tmpdir(), "r-engine-physics-pair-"));
	try {
		const cache = path.join(root, "cache"), job = path.join(root, "job"), next = path.join(root, "next");
		const raw = { hash: s.hash, preludeHash, studio, mode: "trace", sides: { server: lines(cube(0)) },
			cadence: { server: { dt: [1/60,1/60], wall: [0,1/60], slow: null } } };
		atomic(path.join(job, s.name, "1.json"), JSON.stringify(raw));
		keepAcceptedTakes(s, job, 2, cache, "trace", "first-session");
		keepAcceptedTakes(s, job, 2, cache, "trace", "first-session");
		assert.equal(resumeTakes(s, next, 2, cache, "trace"), 1);
		assert.equal(resumeTakes(s, next, 2, cache, "timing"), 0);
		keepAcceptedTakes(s, job, 2, cache, "trace", "second-session");
		assert.equal(resumeTakes(s, next, 2, cache, "trace"), 2);
		const left = JSON.parse(fs.readFileSync(path.join(next, s.name, "0.json")));
		const right = JSON.parse(fs.readFileSync(path.join(next, s.name, "1.json")));
		assert.notEqual(left.takeId, right.takeId);
		assert.equal(fixture(s, [left, right]).takes.length, 2);
		assert.throws(() => fixture(s, [left, { ...right, clock: "frame" }]), /same Studio clock/);
		const tampered = { ...raw, cadence: { server: { dt: [0.040,1/60], wall: [0,1/60], slow: null } } };
		assert.throws(() => fixture(s, [tampered, tampered]), /slow shared/);
		const timeout = { success: false, sessionId: "lost", server: { nativeStatus: null }, clients: [{ nativeStatus: 623 }] };
		assert.ok(nativeJobTimeout(timeout));
		const clean = { nativeStatus: 64, exitCode: 0 }, expired = { nativeStatus: 623, exitCode: 1 };
		assert.ok(nativeJobTimeout({ ...timeout, server: clean, clients: [expired] }));
		assert.ok(nativeJobTimeout({ ...timeout, server: expired, clients: [clean] }));
		assert.equal(nativeJobTimeout({ ...timeout, server: clean, clients: [clean] }), false);
		assert.equal(nativeJobTimeout({ ...timeout, server: { nativeStatus: 64, exitCode: 1 }, clients: [expired] }), false);
		assert.equal(nativeJobTimeout({ ...timeout, server: { nativeStatus: 64 }, clients: [expired] }), false);
		assert.equal(nativeJobTimeout({ ...timeout, server: { nativeStatus: 627 } }), false);
		assert.equal(nativeJobTimeout({ ...timeout, clients: [{ nativeStatus: null }] }), false);
		const scratch = path.join(root, "restart");
		let launches = 0;
		await recoverTimeouts({ scratch, takes: 2, timing: false }, [s], async m => {
			launches++;
			if (launches === 1) {
				atomic(path.join(scratch, "session", "native-result.json"), JSON.stringify(timeout));
				atomic(path.join(scratch, s.name, "1.json"), JSON.stringify({ ...raw, clockReason: "server follower" }));
				atomic(path.join(scratch, s.name, "0.json"), "{");
				atomic(path.join(scratch, s.name, "0.json.rejected-1"), JSON.stringify(tampered.cadence));
				throw Object.assign(new Error("job expired"), { nativeTimeout: timeout });
			}
			assert.deepEqual(m.resumed, { [s.name]: 1 });
			const kept = JSON.parse(fs.readFileSync(path.join(scratch, s.name, "0.json")));
			assert.ok(kept.takeId);
			assert.equal(fixture(s, [kept, raw]).takes[0].server.clockReason, "server follower");
			assert.equal(fs.existsSync(path.join(scratch, s.name, "1.json")), false);
			assert.ok(fs.existsSync(path.join(scratch, "lost-sessions/1/session/native-result.json")));
		}, path.join(root, "restart-cache"));
		assert.equal(launches, 2);
		const disconnected = path.join(root, "closed-stream");
		let connections = 0;
		await recoverTimeouts({ scratch: disconnected, takes: 2, timing: false }, [s], async manifest => {
			if (++connections === 1) {
				atomic(path.join(disconnected, s.name, "0.json"), JSON.stringify(raw));
				throw Object.assign(new Error("The headless stream closed before a terminal result"), { transportLost: true });
			}
			assert.deepEqual(manifest.resumed, {});
			assert.ok(fs.existsSync(path.join(disconnected, "lost-sessions/1", s.name, "0.json")));
		}, path.join(root, "closed-cache"));
		assert.equal(connections, 2);
		const missed = path.join(root,"missed-clock"), earlier = path.join(root,"earlier-clock");
		keepAcceptedTakes(s,job,2,earlier,"trace","earlier-healthy-session");
		let clockAttempts = 0;
		await recoverTimeouts({scratch:missed,takes:2,timing:false},[s],async manifest => {
			if (++clockAttempts === 1) {
				atomic(path.join(missed,s.name,"1.json"),JSON.stringify({...raw,sides:{server:lines(cube(9))}}));
				atomic(path.join(missed,"session","frames.csv"),"lockstep_late,411,30000,0\n");
				throw Object.assign(frameClockFailure("lockstep_late,411,30000,0"),{nativeTimeout:timeout});
			}
			assert.deepEqual(manifest.resumed,{[s.name]:1});
			assert.ok(fs.existsSync(path.join(missed,"lost-sessions/1",s.name,"1.json")));
			assert.equal(fs.existsSync(path.join(missed,s.name,"1.json")),false);
			const kept = JSON.parse(fs.readFileSync(path.join(missed,s.name,"0.json"),"utf8"));
			assert.equal(kept.takeId,digest(JSON.stringify(["earlier-healthy-session",s.name,1])));
			assert.deepEqual(kept.sides,raw.sides);
		},earlier);
		assert.equal(clockAttempts,2);
		const repeated = path.join(root,"repeated-missed-clock");
		let unhealthy = 0;
		await assert.rejects(recoverTimeouts({scratch:repeated,takes:2,timing:false},[s],async () => {
			unhealthy++;
			atomic(path.join(repeated,"session","frames.csv"),"clock_overrun,72\n");
			throw frameClockFailure("clock_overrun,72");
		},path.join(root,"no-healthy-takes")),/three times without further progress/);
		assert.equal(unhealthy,3);
		for (const attempt of [1,2,3])
			assert.ok(fs.existsSync(path.join(repeated,"lost-sessions",String(attempt),"session","frames.csv")));

		const previousArchive = process.env.R_ENGINE_PHYSICS_ARCHIVE;
		try {
			process.env.R_ENGINE_PHYSICS_ARCHIVE = path.join(root, "physics-archive");
			const distinct = { ...raw, sides: { server: lines(cube(3)) } };
			const expected = fixture(s, [raw, distinct]), text = serializeFixture(expected), manifest = descriptor(expected, text);
			assert.throws(() => readArchived(manifest), ArchiveUnavailable);
			storeArchived(manifest, text);
			assert.deepEqual(expandFixture(readArchived(manifest)), expected);
			assert.notDeepEqual(expandFixture(readArchived(manifest)), fixture(s, [raw, raw]));
			assert.throws(() => readArchived({ ...manifest, count: 3 }), /identity/);
			assert.throws(() => readArchived({ ...manifest, scenarioHash: "another" }), /identity/);
			const file = path.join(process.env.R_ENGINE_PHYSICS_ARCHIVE, "objects", manifest.sha256.slice(0,2), manifest.sha256 + ".json");
			atomic(file, text.slice(0,-1) + " ");
			assert.throws(() => readArchived(manifest), /Corrupt/);
			const unavailable = { name: s.name, status: "error", reference: { coverage: "unavailable" } };
			assert.equal(regression(unavailable, { matched: [], gaps: { [s.name]: "known" } }, true), false);
			assert.equal(regression(unavailable, { matched: [s.name], gaps: {} }, true), true);
			assert.equal(regression({ ...unavailable, status: "exact" }, { matched: [s.name], gaps: {} }, true), true);
		} finally {
			if (previousArchive === undefined) delete process.env.R_ENGINE_PHYSICS_ARCHIVE;
			else process.env.R_ENGINE_PHYSICS_ARCHIVE = previousArchive;
		}
	} finally {
		if (path.dirname(fs.realpathSync(root)) === fs.realpathSync(os.tmpdir())) fs.rmSync(root, { recursive: true, force: true });
	}
});

test("chunked parseTrace, direct scenario lookup, and async byte sizing match synchronous paths", async () => {
	const rawLines = [
		"f0 cube 0 -0 1 0 0 0 1 1.5e-2 -2.25 0 0 0 0",
		"f1 cube 1 0 -0 0 0 0 1 0 0 0 0 0 0",
		"f2 cube gone",
		"n1 note 42",
		"e2 touch floor",
		"PH-END 5",
	];
	const joined = parseTrace(rawLines.join("\n"), 2);
	const chunked = parseTrace([rawLines.slice(0, 2).join("\n"), rawLines.slice(2).join("\n")], 2);
	assert.deepStrictEqual([...chunked.items.get("cube").rows], [...joined.items.get("cube").rows]);
	assert.deepStrictEqual(chunked.notes, joined.notes);
	assert.deepStrictEqual(chunked.events, joined.events);
	const prefixed = parseTrace([
		"client> f0 ignore 0 0 0 0 0 0 1 0 0 0 0 0 0\n" + rawLines.slice(0, 3).map(l => "server> " + l).join("\n"),
		rawLines.slice(3).map(l => "server> " + l).join("\n"),
	], 2, 1, "server> ");
	assert.deepStrictEqual([...prefixed.items.get("cube").rows], [...joined.items.get("cube").rows]);
	assert.throws(() => parseTrace(["f0 cube 0 0 0 0 0 0 1 0 0 0 0 0 0 99", "PH-END 1"], 0), /invalid f sample/);
	assert.throws(() => parseTrace(["f0 cube 0 0 0 0 0 0 0 0 0 0 0 0 0", "PH-END 1"], 0), /quaternion/);

	const syncAll = scenarios();
	const asyncAll = await scenariosAsync();
	assert.deepStrictEqual(asyncAll, syncAll);
	const directOne = await scenariosDirectAsync(["seed/ball-drop"]);
	assert.deepStrictEqual(directOne, syncAll.filter(x => x.name === "seed/ball-drop"));
	const directGroup = await scenariosDirectAsync(["seed"]);
	assert.deepStrictEqual(directGroup, syncAll.filter(x => x.name.startsWith("seed/")));
	assert.equal(await scenariosDirectAsync(["ball-drop"]), null);
	assert.equal(await bytesAsync(), bytes());
});

test("a witness step count every take agrees on and r-engine misses is a divergence", () => {
	const clock = ticks => ({ motionClock: { source: "measured fine steps", ticks } });
	const takes = [clock([6,4,4,4]), clock([6,4,4,4])];
	assert.deepEqual(clockDivergence(clock([6,0,0,0]), takes), { frame: 2, label: "physics clock", field: "witness steps", rEngine: 0, roblox: [4,4] });
	// PH1 holds the creation phase's birth ticks; unknown or disputed frames prove nothing.
	assert.equal(clockDivergence(clock([7,4,4,4]), takes), null);
	assert.equal(clockDivergence(clock([6,null,4,4]), takes), null);
	assert.equal(clockDivergence(clock([6,0,4,4]), [clock([6,4,4,4]), clock([6,0,4,4])]), null);
});

test("the free witness times a NextGen rate increase whose first step keeps the old step's gravity", () => {
	// [ticks of time, ticks of gravity] per step: two coarse frames, two half frames
	// starting with a lagged coarse impulse, then fine frames starting with a lagged half one.
	const frames = [[[4,4]], [[4,4]], [[2,4],[2,2]], [[2,2],[2,2]], [[1,2],[1,1],[1,1],[1,1]], [[1,1],[1,1],[1,1],[1,1]]];
	const witness = excess => {
		let x=0, y=600, vy=0, tick=0;
		const at=()=>({p:[x,y,3],v:[15,vy,0],g:240,distributedGameTime:String(tick/240)});
		const initial=at(), samples=[];
		let first;
		for (const [f, steps] of frames.entries()) {
			for (const [s, [time, gravity]] of steps.entries()) {
				vy=Math.fround(vy-gravity-(f===4 && s===0 ? excess : 0));
				y=Math.fround(y+vy*time/240); x+=time/16; tick+=time;
			}
			first??=at();
			samples.push([x,y,3,15,vy,0,240,240,Math.fround(1/60),tick/240,1].join(","));
		}
		return {version:2,sampleFormat:2,signal:"Heartbeat",sceneDgt:"0",born:initial,ph0:initial,ph1:first,
			preGravity:240,setupPosts:0,dt:Math.fround(1/60),samples:samples.join(" ")};
	};
	// The legacy solver has no such step: its clocks still disagree there.
	assert.deepEqual(stepMeasurement(witness(0), frames.length).unknown, [3,5]);
	useRateIncreaseRule(true);
	try {
	const measured = stepMeasurement(witness(0), frames.length);
	assert.deepEqual(measured.ticks, [4,4,4,4,4,4]);
	assert.deepEqual(measured.rateIncreases, [3,5]);
	assert.deepEqual(measured.integrations.map(v=>[v.fine,v.half,v.coarse]), [[0,0,1],[0,0,1],[0,2,0],[0,2,0],[4,0,0],[4,0,0]]);
	// An excess that is not the drop from the previous stride stays unknown.
	const odd = stepMeasurement(witness(1), frames.length);
	assert.deepEqual(odd.unknown, [5]);
	assert.equal(odd.frameReasons[4], "gravity and translation clocks disagree");
	} finally { useRateIncreaseRule(false); }
});

test("the free witness distinguishes fine, half and coarse integrations at equal callback deltas", () => {
	const schedules = [[1,1,1,1], [4], [], [2,2], [1,4]];
	let x=0, y=12, vy=0, tick=0;
	const at=()=>({p:[x,y,3],v:[15,vy,0],g:240,distributedGameTime:String(tick/240)});
	const initial=at(), samples=[];
	let first;
	for (const steps of schedules) {
		for (const stride of steps) { vy-=stride; y+=vy*stride/240; x+=stride/16;tick+=stride; }
		first??=at();
		samples.push([x,Math.fround(y),3,15,vy,0,240,240,Math.fround(1/60),tick/240,1].join(","));
	}
	const w={version:2,sampleFormat:2,signal:"Heartbeat",sceneDgt:"0",born:initial,ph0:initial,ph1:first,
		preGravity:240,setupPosts:0,dt:Math.fround(1/60),samples:samples.join(" ")};
	const measured=stepMeasurement(w,5);
	assert.deepEqual(measured.ticks,[4,4,0,4,5]);
	assert.deepEqual(measured.integrations.map(v=>[v.count,v.fine,v.half,v.coarse]),[[4,4,0,0],[1,0,0,1],[0,0,0,0],[2,0,2,0],[2,1,0,1]]);
	assert.deepEqual(measured.held,[3]);assert.deepEqual(measured.unknown,[]);
	assert.ok(Math.abs(measured.sumSquared[0]-4)<.002);assert.ok(Math.abs(measured.sumSquared[1]-16)<.002);
	assert.equal(birthMeasurement(w).nominalPredictionConfirmed,true);
	assert.equal(timeResidue("19.587500000000002"),1);
	assert.equal(timeResidue(""),null);
	assert.deepEqual(creationInventory({strings:["Part"],times:["0.0125"],rows:[[1,1,0,1,1,1],[1,3,0,1,1,1]]},5).residues,[3]);
	const bad=[...samples];bad[2]=bad[2].replace(/,1$/,",0");
	assert.deepEqual(stepMeasurement({...w,samples:bad.join(" ")},5).unknown,[3]);
	assert.throws(()=>stepMeasurement(w,5,Array(5).fill(.025)),/different PH/);
});


test("physical holds must match and unknown or missing witnesses cannot inherit callback time", () => {
	const scene={...s,frames:4}, base=trace([0,1,2,3,4].map(f=>row(f)),4);
	const physical=ticks=>({...base,motionClock:{source:"measured fine steps",ticks,dt:Array(4).fill(1/60)}});
	const a=physical([5,4,0,4]), b=physical([4,4,4,4]);
	const same=compare(scene,a,[a,a]);
	assert.equal(same.status,"exact");assert.equal(same.alignment.commonSeconds,13/240);
	assert.deepEqual(same.alignment.takes[0].physical.heldFrames,[3]);
	const lost=compare(scene,b,[a,a]);
	assert.equal(lost.alignment.coverage,"partial");assert.equal(lost.alignment.lastGridFrame,2);
	assert.equal(lost.alignment.takes[0].physical.assessedThroughPH,2);
	const bad=compare(scene,b,[physical([4,null,4,4])]);
	assert.equal(bad.alignment.lastGridFrame,1);assert.deepEqual(bad.alignment.takes[0].physical.unknownFrames,[2]);
	assert.equal(compare(scene,base,[a]).alignment.lastGridFrame,0);
	assert.equal(compare(scene,b,[a,clocked(base,Array(4).fill(1/60))]).alignment.lastGridFrame,0);
});

test("a rejected motion clock stops before the scene and records its native reply", async t => {
	const saved = [];
	const requests = [];
	t.mock.method(fs, "writeFileSync", (_path, value) => saved.push(JSON.parse(value)));
	const sim = { async run(_role, program) {
		const tag = /request\.Name = "SCALE\\t([\w-]+)\\t-1"/.exec(program)?.[1];
		assert.ok(tag && tag.length <= 40);
		requests.push(tag);
		return "BAD\t" + tag;
	} };
	for (let i = 0; i < 2; i++) {
		await assert.rejects(selectClock(sim, 0, "unused", false), /Frame clock rejected: SCALE returned BAD .*retry capture/);
	}
	assert.equal(new Set(requests).size, 2);
	assert.deepEqual(saved.map(e => e.clock), ["unselected", "unselected"]);
	assert.deepEqual(saved.map(e => e.reply), requests.map(tag => "BAD\t" + tag));
});

test("repeatable traces use binary32 spacing and physical absolute floors", () => {
	const u = spacing(16);
	assert.ok(close32(16, 16 + 8 * u));
	assert.ok(!close32(16, 16 + 9 * u));
	assert.ok(close32(5.99725437, 5.99725485));
	assert.ok(close32(0, 2.13e-13));
	assert.ok(!close32(0, 1.1e-6));
	const quarter = [0, Math.SQRT1_2, 0, Math.SQRT1_2];
	assert.equal(rotationExcess(8 * spacing(90), quarter, 0, quarter, 0), 0);
	assert.ok(rotationExcess(9 * spacing(90), quarter, 0, quarter, 0) > 0);
	const identity = [0,0,0,1];
	assert.equal(rotationExcess(1e-5, identity, 0, identity, 0), 0);
	assert.ok(rotationExcess(1.1e-5, identity, 0, identity, 0) > 0);
	const raw = [0, 1, 2].map(i => row(i, 0));
	const negative = trace(raw.map(line => line.replace("cube 0 ", "cube -0 ")));
	const native = trace(raw);
	const result = compare(s, negative, [native, native]);
	assert.equal(result.status, "exact");
	assert.equal(result.precision.bitExact, false);
	assert.equal(result.precision.maxUlp.position, 0);
	assert.equal(compare(s, native, [native, native]).precision.bitExact, true);
});

test("a measured DGT selects a replay even when the solver's observed impulse differs", () => {
	const native = {worldPhase: 1};
	const rEngine = {phaseVersion: 2, worldPhase: 1, phaseSource: "override", measuredWorldPhase: 1,
		measuredBirthTicks: 5, scheduleConfirmed: true};
	assert.ok(effectivePhase(rEngine, 7, native));
	assert.ok(!effectivePhase({...rEngine, measuredWorldPhase: 3}, 7, native));
	assert.ok(!effectivePhase({...rEngine, scheduleConfirmed: false}, 7, native));
});

test("setup yields replay the measured durations and require every intervening callback", () => {
	const witness = {setupPosts: 2, sceneDgt: "1", ph0: {distributedGameTime: String(1+8/240)}};
	assert.deepEqual(setupDeltas(witness, [1, 1+3/240, 1+8/240]), [Math.fround(3/240), Math.fround(5/240)]);
	assert.equal(setupDeltas(witness, [1]), null);
	assert.deepEqual(setupDeltas({setupPosts: 0}), []);
});

test("horizontal travel measures zero-gravity time, preserves a hold and leaves moving strides unresolved", () => {
	const ph0 = {p:[0,12,3],v:[15,0,0],g:0};
	const samples = [[.375,12,3,15,0,0,0,0,1/60,.025,1],[.375,12,3,15,0,0,0,0,1/60,.042,1],
		[.625,12,3,15,0,0,24,24,1/60,.059,1]];
	const make = values => ({version:2,sampleFormat:2,signal:"Heartbeat",sceneDgt:"0.008333333333",
		ph0,born:ph0,ph1:{...ph0,p:[.375,12,3]},setupPosts:0,preGravity:0,dt:1/60,
		samples:values.map(row=>row.join(",")).join(" ")});
	const witness = make(samples);
	const birth = birthMeasurement(witness);
	assert.equal(birth.verticalTicks,null);
	assert.equal(birth.horizontalBirthTicks,6);
	const measured = stepMeasurement(witness,3);
	assert.deepEqual(measured.ticks,[6,0,4]);
	assert.deepEqual(measured.horizontalOnly,[1,2,3]);
	assert.deepEqual(measured.integrations,[null,{fine:0,half:0,coarse:0,count:0},null]);
	assert.deepEqual(stepMeasurement(witness,3,null,false).ticks,[null,null,null]);
	for (const [component,value] of [[0,.395],[1,14],[2,4],[3,12],[4,2],[5,1],[10,0]]) {
		const bad = samples.map(r=>[...r]);
		bad[0][component] = value;
		assert.equal(stepMeasurement(make(bad),3).ticks[0],null);
	}
	const scene={...s,frames:3};
	const observed={...trace([0,1,2,3].map(f=>row(f)),3),motionClock:{source:"measured fine steps",ticks:measured.ticks,integrations:measured.integrations,horizontalFrames:measured.horizontalOnly}};
	const result=compare(scene,observed,[observed,observed]);
	assert.equal(result.alignment.coverage,"full");
	assert.equal(result.alignment.takes[0].physical.channel,"horizontal displacement");
	assert.deepEqual(result.alignment.takes[0].physical.unresolvedStrideFrames,[1,3]);
});

test("per-body pages retain binary64 signs and reject a partial or altered recording", async () => {
	const {collectBodyPages,inspectBodyHistory,exportBodyFrames}=await import("./body-history.mjs");
	const zlib=await import("node:zlib");
	const bytes=Buffer.alloc(9+18*8);
	bytes.writeUInt32LE(1,4); bytes[8]=31;
	for(let i=0;i<18;i++)bytes.writeDoubleLE(i===1?-0:i===2?1+2**-40:i,9+8*i);
	const packed=zlib.zstdCompressSync(bytes).toString("base64");
	const descriptor={version:1,parts:1,samples:2,changes:1,blocks:1};
	const line="PH-OBJECTS 1 1 1 "+packed;
	const {history,trace:remaining}=collectBodyPages([line,"PH-END"],descriptor,1);
	assert.deepEqual(remaining,["PH-END"]);
	const seen=[]; inspectBodyHistory(history,r=>seen.push(r.state));
	assert.equal(seen[0].position[2],1+2**-40);
	assert.ok(Object.is(seen[0].position[1],-0));
	assert.throws(()=>collectBodyPages([line.replace("1 1 1","1 2 2")],descriptor,1),/order/);
	assert.throws(()=>inspectBodyHistory({...history,sha256:"invalid"}),/checksum/);
	const dir=fs.mkdtempSync(path.join(os.tmpdir(),"physics-history-"));
	const take=path.join(dir,"take.json"),out=path.join(dir,"frames.ndjson");
	try {
		const witness={samples:"0,0,0,15,0,0,0,0,0.016,0.016,1",ph0:{g:0},
			creations:{strings:["Part","probe"],rows:[[1,1,0,1,1,2]]},bodyStates:history};
		const raw={nativeSession:"native",birth:{server:witness}};
		fs.writeFileSync(take,JSON.stringify(raw));
		exportBodyFrames(take,"probe",out);
		const bytes=fs.readFileSync(out,"utf8");
		assert.match(bytes,/"-0"/);
		assert.throws(()=>exportBodyFrames(take,"probe",out),/EEXIST/);
		assert.equal(fs.readFileSync(out,"utf8"),bytes);
		witness.bodyStates={...history,sha256:"altered"};
		fs.writeFileSync(take,JSON.stringify(raw));
		const bad=path.join(dir,"bad.ndjson");
		assert.throws(()=>exportBodyFrames(take,"probe",bad),/checksum/);
		assert.ok(!fs.existsSync(bad));
		assert.deepEqual(fs.readdirSync(dir).sort(),["frames.ndjson","take.json"]);
	} finally {
		for (const name of fs.readdirSync(dir)) fs.unlinkSync(path.join(dir,name));
		fs.rmdirSync(dir);
	}
});

test("an independent free body must corroborate a disputed primary interval", async () => {
	const {measuredPhysicalClock}=await import("./body-history.mjs");
	const start=vy=>({p:[0,0,3],v:[15,vy,0],g:240});
	const tick=(x,y,vy)=>[x,y,3,15,vy,0,240,240,1/60,1/60,1].join(",");
	const base={version:2,sampleFormat:2,ph0:start(0),samples:tick(.25,-1/15,-5),independentClock:{bodyId:1}};
	const control=(x,vy)=>({ph0:start(64),samples:tick(x,1,vy)});
	const recovered=measuredPhysicalClock({...base,controlReadings:control(.25,60)},1);
	assert.deepEqual(recovered.ticks,[4]); assert.deepEqual(recovered.independent.recovered,[1]);
	assert.deepEqual(recovered.integrations,[null]);
	const neither=measuredPhysicalClock({...base,controlReadings:control(.375,58)},1);
	assert.deepEqual(neither.ticks,[null]);
	const disagreement=measuredPhysicalClock({...base,samples:tick(.25,-1/15,-4),controlReadings:control(.375,58)},1);
	assert.deepEqual(disagreement.ticks,[4]);
	assert.deepEqual(disagreement.independent.differentAdvances,[{frame:1,primary:4,control:6}]);
	const horizontal=(x)=>[x,0,3,15,0,0,0,0,1/60,1/60,1].join(",");
	const zero={...start(0),g:0};
	const conflict=measuredPhysicalClock({...base,ph0:zero,samples:horizontal(.25),
		controlReadings:{ph0:zero,samples:horizontal(.375)}},1);
	assert.deepEqual(conflict.ticks,[4]); assert.deepEqual(conflict.horizontalOnly,[1]);
	assert.deepEqual(conflict.independent.differentAdvances,[{frame:1,primary:4,control:6}]);
	assert.throws(()=>measuredPhysicalClock(base,1),/samples are missing/);
	// A NextGen rate-increase reading (one half step that keeps the coarse step's
	// gravity) yields to an independent body that counts a different advance.
	useRateIncreaseRule(true);
	try {
		const lagged={...base,samples:[tick(.25,-1/15,-4),tick(.375,-2/15,-8)].join(" ")};
		const two=(a,b)=>({ph0:start(64),samples:[tick(.25,1,60),tick(a,1,b)].join(" ")});
		assert.deepEqual(measuredPhysicalClock({...lagged,controlReadings:two(.375,58)},2).ticks,[4,2]);
		const contradicted=measuredPhysicalClock({...lagged,controlReadings:two(.5,56)},2);
		assert.deepEqual(contradicted.ticks,[4,4]); assert.deepEqual(contradicted.independent.recovered,[2]);
	} finally { useRateIncreaseRule(false); }
});

test("the solver flag hashes are provenance with the pinned overrides applied", async () => {
	const { solverFlags } = await import("./solver.mjs");
	const cache = { DFFlagSimPrimalFiniteCompliance: "True", DFIntPhysicsSolverExplosionsHundrethsPercentage: "1000",
		FFlagSimRuntimeContentAuthorMetadata: "True", FFlagNextGenerationPhysicsSolverBetaFeature: "False", DFFlagSimPrimalFiniteCompliance_Staged: "True;Rollout" };
	const overrides = "FFlagNextGenerationPhysicsSolverBetaFeature=True;FFlagNextGenerationPhysicsSolverThreePhaseRolloutProperty=True";
	const a = solverFlags(JSON.stringify(cache), overrides);
	assert.deepEqual(Object.keys(a.flags), ["DFFlagSimPrimalFiniteCompliance", "DFIntPhysicsSolverExplosionsHundrethsPercentage",
		"FFlagNextGenerationPhysicsSolverBetaFeature", "FFlagNextGenerationPhysicsSolverThreePhaseRolloutProperty"]);
	assert.equal(a.flags.FFlagNextGenerationPhysicsSolverBetaFeature, "True");
	const reordered = Object.fromEntries(Object.entries(cache).reverse());
	assert.equal(solverFlags(JSON.stringify(reordered), overrides).sha256, a.sha256);
	assert.notEqual(solverFlags(JSON.stringify({ ...cache, DFFlagSimPrimalFiniteCompliance: "False" }), overrides).sha256, a.sha256);
});

test("a capture reads only the pinned flag file and every role must have applied it", async () => {
	const { pinnedFlagFile, checkFlagCacheReads, flagCacheReads } = await import("./solver.mjs");
	const { createHash } = await import("node:crypto");
	const dir = fs.mkdtempSync(path.join(os.tmpdir(), "r-engine-flag-file-"));
	const { HARNESS_ENV } = await import("./harness.mjs");
	const keys = ["R_ENGINE_PHYSICS_FLAG_FILE", `${HARNESS_ENV}_FLAG_FILE`, `${HARNESS_ENV}_FLAG_OVERRIDES`];
	const saved = Object.fromEntries(keys.map(k => [k, process.env[k]]));
	try {
		const text = JSON.stringify({ DFIntDebugSimPrimalPosStageMinComplianceE7: "1", DFFlagSimLevitationSkipInactiveBodyUpdates: "True" });
		const sha = createHash("sha256").update(text).digest("hex");
		const profile = { name: "nextgen", flagFile: sha, overrides: "FFlagNextGenerationPhysicsSolverThreePhaseRolloutProperty=True" };
		for (const k of keys) delete process.env[k];
		assert.throws(() => pinnedFlagFile(profile, dir), /flag file .* is missing/);
		fs.mkdirSync(path.join(dir, "flag-files"));
		const file = path.join(dir, "flag-files", sha + ".json");
		fs.writeFileSync(file, text);
		const pin = pinnedFlagFile(profile, dir);
		assert.equal(pin.file, path.resolve(file));
		assert.equal(pin.flagFile, sha);
		assert.equal(pin.overrides, profile.overrides);
		fs.writeFileSync(file, text.replace("True", "False"));
		assert.throws(() => pinnedFlagFile(profile, dir), /has SHA-256 .* the nextgen pin is/);
		fs.writeFileSync(file, text);
		process.env[`${HARNESS_ENV}_FLAG_OVERRIDES`] = "FFlagDebugNextGenerationPhysicsSolverDefaultEnabled=True";
		assert.throws(() => pinnedFlagFile(profile, dir), new RegExp(`${HARNESS_ENV}_FLAG_OVERRIDES is set`));
		delete process.env[`${HARNESS_ENV}_FLAG_OVERRIDES`];
		// After the session: each role's last flag_cache line must name the file and its SHA-256.
		const log = (name, line) => { const p = path.join(dir, name); fs.writeFileSync(p, "phase name=dll_init\r\n" + line + "\r\n"); return p; };
		const good = `flag_cache source=file bytes=${text.length} sha256=${sha}`;
		const native = { server: { logPath: log("server.log", good) }, clients: [{ logPath: log("client-1.log", good) }] };
		assert.deepEqual(Object.keys(checkFlagCacheReads(native, profile)), ["server", "client 1"]);
		native.clients[0].logPath = log("client-1.log", `flag_cache source=shared bytes=9 sha256=${"0".repeat(64)}`);
		assert.throws(() => checkFlagCacheReads(native, profile), /client 1 applied flag cache shared 000000000000/);
		native.clients[0].logPath = log("client-1.log", "no flag line");
		assert.throws(() => checkFlagCacheReads(native, profile), /client 1 applied flag cache \(no flag_cache line\)/);
		assert.equal(flagCacheReads(native)["client 1"], null);
		assert.throws(() => checkFlagCacheReads({}, profile), /names no role logs/);
	} finally {
		for (const k of keys) if (saved[k] === undefined) delete process.env[k]; else process.env[k] = saved[k];
		fs.rmSync(dir, { recursive: true, force: true });
	}
});

// A PROP chunk's property name: its byte length (u32, little-endian), then the name.
const propName = name => { const length = Buffer.alloc(4); length.writeUInt32LE(name.length); return Buffer.concat([length, Buffer.from(name)]); };

test("the nextgen place carries the solver property and the witness rejects the other solver", async () => {
	const { solvers, solverPlace, checkSolverPlace, checkWitness } = await import("./solver.mjs");
	const xml = fs.readFileSync(path.join(here, "empty.rbxlx"), "utf8");
	assert.equal(solverPlace(xml, solvers.legacy), xml);
	assert.match(solverPlace(xml, solvers.nextgen), /<token name="NextGenerationPhysicsSolver">2<\/token>/);
	const prop = value => Buffer.concat([Buffer.from("PROP\0\0"), propName("NextGenerationPhysicsSolver"), Buffer.from([0x12, 0, 0, 0, value])]);
	assert.doesNotThrow(() => checkSolverPlace(prop(2), solvers.nextgen));
	assert.throws(() => checkSolverPlace(prop(1), solvers.nextgen), /does not carry/);
	assert.throws(() => checkSolverPlace(Buffer.from("PROP"), solvers.nextgen), /does not carry/);
	assert.doesNotThrow(() => checkSolverPlace(Buffer.from("PROP"), solvers.legacy));
	assert.equal(checkWitness("server", { property: "Enabled", springY: "295", streaming: false }, solvers.nextgen).solver, "nextgen");
	assert.throws(() => checkWitness("server", { property: "Enabled", springY: "-3.51399158e+10" }, solvers.nextgen), /server solver witness/);
	assert.throws(() => checkWitness("client 1", { property: "Disabled", springY: "295" }, solvers.nextgen), /client 1 solver witness/);
	assert.throws(() => checkWitness("server", { property: "unreadable", springY: "295" }, solvers.legacy), /solver witness/);
	assert.equal(solvers.nextgen.identity, 2);
	assert.equal(checkWitness("server", { property: "unreadable", springY: "295", streaming: false }, solvers.nextgen).solver, "nextgen");
	assert.throws(() => checkWitness("server", { property: "unreadable", springY: "-3.51399158e+10", streaming: false }, solvers.nextgen), /solver witness/);
});

test("a scene's security-gated members come from r-engine's reflection data on the classes physics scenes reach", async () => {
	const { gatedMembers } = await import("./security.mjs");
	assert.deepEqual(gatedMembers("local ok = pcall(function() workspace.FallenPartsDestroyHeight = -40 end)"), ["Workspace.FallenPartsDestroyHeight Write"]);
	// Reading it is open to game scripts; File.Size and SurfaceGui.Shape share names with part members.
	assert.deepEqual(gatedMembers(`PH.note('h', workspace.FallenPartsDestroyHeight)
part.Size = Vector3.one
ball.Shape = Enum.PartType.Ball`), []);
	assert.deepEqual(gatedMembers(`-- workspace.FallenPartsDestroyHeight = 1
--[[ part:GetPhysicsCost() ]]`), []);
	assert.deepEqual(gatedMembers("local cost = part:GetPhysicsCost()"), ["BasePart.GetPhysicsCost Call"]);
});

test("another solver's truth has its own identity and folder", async () => {
	const { useSolver, legacyBuild } = await import("./scenario.mjs");
	const scenario = await import("./scenario.mjs");
	const { useExpected, truthPath, expectedRoot } = await import("./truth.mjs");
	const s = { name: "seed/ball-drop" };
	try {
		useSolver("nextgen"); useExpected("nextgen");
		const { solvers } = await import("./solver.mjs");
		assert.equal(scenario.studioBuild, solvers.nextgen.build);
		assert.equal(scenario.studio, `${solvers.nextgen.build}+nextgen.${solvers.nextgen.flagFile.slice(0, 12)}`);
		assert.equal(truthPath(s), path.join(expectedRoot, "nextgen", "seed", "ball-drop.json"));
		assert.throws(() => useSolver("primal"), /Choose --solver legacy or nextgen/);
	} finally { useSolver("legacy"); useExpected("legacy"); }
	assert.equal(scenario.studio, legacyBuild);
	assert.equal(scenario.studioBuild, legacyBuild);
	assert.equal(truthPath(s), path.join(expectedRoot, "seed", "ball-drop.json"));
});

test("Studio 0.749 startup profiles isolate truth and verify the streaming radius on each role", async () => {
	const { startupProfile, solverPlace, checkSolverPlace, checkWitness } = await import("./solver.mjs");
	const { expectedFor } = await import("./truth.mjs");
	const xml = fs.readFileSync(path.join(here, "empty.rbxlx"), "utf8");
	const keys = new Set();
	try {
		for (const [setting, value] of [["Default",0], ["Disabled",1], ["Enabled",2]]) {
			for (const radius of [null, 256, 512]) {
				const profile = useSolver("nextgen", { setting, radius });
				assert.ok(!keys.has(studio));
				keys.add(studio);
				assert.equal(path.basename(expectedFor(profile.key)), profile.key);
				const place = solverPlace(xml, profile);
				assert.ok(place.includes(`<token name="NextGenerationPhysicsSolver">${value}</token>`));
				assert.ok(place.includes(`<bool name="StreamingEnabled">${radius !== null}</bool>`));
				assert.equal(place.includes(`<int name="StreamingTargetRadius">${radius}</int>`), radius !== null);
				const prop = Buffer.concat([propName("NextGenerationPhysicsSolver"), Buffer.from([0x12,0,0,0,value])]);
				checkSolverPlace(prop, profile);
				const observed = { property: setting, springY: setting === "Enabled" ? "295" : "-1e9", streaming: radius !== null, radius };
				assert.equal(checkWitness("server", observed, profile).property, setting);
				assert.throws(() => checkWitness("client", { ...observed, streaming: !observed.streaming }, profile), /startup witness/);
				if (radius !== null) assert.throws(() => checkWitness("client", { ...observed, radius:64 }, profile), /target radius/);
				// A game-identity witness reads neither the property nor the radius; the spring must still behave.
				const unread = { ...observed, property: "unreadable", radius: radius === null ? null : "unreadable" };
				assert.equal(checkWitness("server", unread, profile).property, "unreadable");
				if (setting !== "Default") assert.throws(() => checkWitness("server", { ...unread, springY: setting === "Enabled" ? "-1e9" : "295" }, profile), /solver witness/);
				assert.throws(() => checkWitness("server", unread, { ...profile, identity: 8 }), /solver witness/);
			}
		}
		assert.equal(startupProfile("nextgen").key, "nextgen");
		// Pinned place settings: their own truth folder, written into the place, checked in the place and on each role.
		const pinned = useSolver("nextgen", { method: "Fixed", touchGroups: "on" });
		assert.equal(pinned.key, "nextgen-enabled-streaming-off-stepping-fixed-touchgroups-on");
		assert.deepEqual(pinned.startup, { setting: "Enabled", radius: null, method: "Fixed", touchGroups: true });
		assert.ok(!keys.has(studio));
		const pinnedPlace = solverPlace(xml, pinned);
		assert.ok(pinnedPlace.includes(`<token name="PhysicsSteppingMethod">1</token>`) && pinnedPlace.includes(`<bool name="TouchesUseCollisionGroups">true</bool>`));
		const enumProp = (name, v) => Buffer.concat([propName(name), Buffer.from([0x12,0,0,0,v])]);
		const placeBytes = (method, groups) => Buffer.concat([enumProp("NextGenerationPhysicsSolver", 2), enumProp("PhysicsSteppingMethod", method),
			propName("TouchesUseCollisionGroups"), Buffer.from([0x02, groups])]);
		checkSolverPlace(placeBytes(1, 1), pinned);
		assert.throws(() => checkSolverPlace(placeBytes(2, 1), pinned), /PhysicsSteppingMethod/);
		assert.throws(() => checkSolverPlace(placeBytes(1, 0), pinned), /TouchesUseCollisionGroups/);
		const seen = { property: "unreadable", springY: "295", streaming: false, radius: "unreadable", method: "Fixed", touchGroups: true };
		assert.equal(checkWitness("server", seen, pinned).method, "Fixed");
		assert.throws(() => checkWitness("server", { ...seen, method: "Adaptive" }, pinned), /place witness/);
		assert.throws(() => checkWitness("server", { ...seen, touchGroups: false }, pinned), /place witness/);
		assert.equal(checkWitness("server", { ...seen, method: "unreadable", touchGroups: "unreadable" }, pinned).method, "unreadable");
		assert.throws(() => checkWitness("server", { ...seen, property: "Enabled", radius: null, method: "unreadable" }, { ...pinned, identity: 8 }), /place witness/);
		assert.equal(startupProfile("nextgen", { method: "Adaptive" }).key, "nextgen-enabled-streaming-off-stepping-adaptive");
		assert.equal(startupProfile("nextgen", { touchGroups: false }).key, "nextgen-enabled-streaming-off-touchgroups-off");
		const fluid = useSolver("nextgen", { fluid: "Experimental" });
		assert.equal(fluid.key, "nextgen-enabled-streaming-off-fluid-experimental");
		assert.deepEqual(fluid.startup, { setting: "Enabled", radius: null, fluid: "Experimental" });
		assert.ok(solverPlace(xml, fluid).includes(`<token name="FluidForces">1</token>`));
		assert.ok(!solverPlace(xml, pinned).includes("FluidForces"));
		const fluidBytes = v => Buffer.concat([enumProp("NextGenerationPhysicsSolver", 2), enumProp("FluidForces", v)]);
		checkSolverPlace(fluidBytes(1), fluid);
		assert.throws(() => checkSolverPlace(fluidBytes(0), fluid), /FluidForces = Experimental/);
		// BasePart chunks carry EnableFluidForces; it must not stand in for the Workspace property.
		const partOnly = Buffer.concat([enumProp("NextGenerationPhysicsSolver", 2), propName("EnableFluidForces"), Buffer.from([0x12,0,0,0,1])]);
		assert.throws(() => checkSolverPlace(partOnly, fluid), /FluidForces/);
		assert.equal(startupProfile("nextgen", { method: "Fixed", fluid: "Default" }).key, "nextgen-enabled-streaming-off-stepping-fixed-fluid-default");
		assert.throws(() => startupProfile("nextgen", { fluid: "experimental" }), /--fluid-forces/);
		assert.throws(() => startupProfile("legacy", { fluid: "Default" }), /require/);
		assert.throws(() => startupProfile("nextgen", { method: "Variable" }), /--stepping/);
		assert.throws(() => startupProfile("nextgen", { touchGroups: "maybe" }), /collision-groups/);
		assert.throws(() => startupProfile("legacy", { method: "Fixed" }), /require/);
		assert.throws(() => startupProfile("nextgen", { setting:"Off" }), /solver-setting/);
		assert.throws(() => startupProfile("legacy", { setting:"Enabled" }), /require/);
		for (const radius of ["foo", 0, -1, 1.5, 2147483648]) assert.throws(() => startupProfile("nextgen",{radius}), /integer/);
	} finally { useSolver("legacy"); }
});

test("the harness's witness bodies are drag-free only under a --fluid-forces profile", async () => {
	const { solverWitness } = await import("./solver.mjs");
	assert.ok(!solverWitness().includes("EnableFluidForces"));
	assert.equal(solverWitness(true).match(/(top|ball)\.EnableFluidForces = false/g)?.length, 2);
	assert.equal(solverWitness(true).replace(/\t(top|ball)\.EnableFluidForces = false\n/g, ""), solverWitness());
	const capture = fs.readFileSync(path.join(here, "capture.mjs"), "utf8");
	assert.match(capture, /body\.CanCollide = false\$\{dragFree\(\) \? "\\n\\tbody\.EnableFluidForces = false" : ""\}/);
	assert.match(capture, /const dragFree = \(\) => solver\.startup\?\.fluid != null;/);
	assert.doesNotMatch(capture, /DescendantAdded/);
	// The birth witness: both of its bodies, Studio side only, and nothing else in the script.
	const { dragFreeObserve } = await import("./capture.mjs");
	const birth = fs.readFileSync(path.join(here, "birth-witness.luau"), "utf8").replace(/\r\n/g, "\n");
	const freed = dragFreeObserve(birth);
	assert.match(freed, /\tpart\.EnableFluidForces = false\n/);
	assert.match(freed, /Name="__PhysicsIndependentClock"[^}]*EnableFluidForces=false \},workspace\)/);
	assert.equal(freed.replace("\tpart.EnableFluidForces = false\n", "").replace(", EnableFluidForces=false", ""), birth);
	assert.throws(() => dragFreeObserve("local x = 1"), /birth-witness\.luau changed/);
	// A CRLF checkout (core.autocrlf) keeps its line endings and gets the same lines.
	const crlf = birth.replace(/\n/g, "\r\n");
	assert.equal(dragFreeObserve(crlf), freed.replace(/\n/g, "\r\n"));
	assert.match(capture, /\$\{observed\(\)\}/);
	assert.doesNotMatch(capture, /\n\$\{observe\}\n/);
});

test("only an acknowledged clock fills empty setup frames using its measured game-time grid", () => {
	const dt = Math.fround(1/60);
	const witness = {setupPosts:3, sceneDgt:"7", ph0:{distributedGameTime:String(7+3*dt)}};
	assert.equal(setupDeltas(witness, []), null);
	assert.deepEqual(setupDeltas(witness, [], true), [dt,dt,dt]);
	assert.deepEqual(setupDeltas({...witness, setupPosts:2}, [], true), [dt,dt,dt]);
	assert.equal(setupDeltas({...witness, setupPosts:1}, [], true), null);
	assert.equal(setupDeltas(witness, [7+dt/2], true), null);
	assert.deepEqual(setupDeltas({...witness, setupTimes:[7+dt,7+2*dt,7+3*dt]}), [dt,dt,dt]);
});

test("a motion capture records the birth witness unless told not to, and the scorer flags takes without one", () => {
	assert.equal(options(["capture", "seed/ball-drop"])["birth-witness"], true);
	assert.equal(options(["capture", "seed/ball-drop", "--independent-clock"])["birth-witness"], "independent");
	assert.equal(options(["capture", "seed/ball-drop", "--no-birth-witness"])["birth-witness"], undefined);
	assert.equal(options(["capture", "seed/ball-drop", "--creation-residue", "0,1,2,3"]).creationResidues.length, 4);
	assert.equal(options(["capture", "seed/ball-drop", "--creation-residue", "0,1,2,3"]).sessions, 1);
	// --sessions N keeps N cold sessions per residue; one residue then takes the combining residue path too.
	assert.deepEqual(options(["capture", "seed/ball-drop", "--creation-residue", "2", "--sessions", "2"]).creationResidues, [2]);
	assert.equal(options(["capture", "seed/ball-drop", "--creation-residue", "0,1,2,3", "--sessions", "3"]).sessions, 3);
	// Without --creation-residue it parses for a named capture (loopback scenes); the capture refuses other scenes.
	assert.equal(options(["capture", "loopback-ownership/auto-reassign-timing", "--sessions", "2"]).creationResidues, undefined);
	assert.throws(() => options(["capture", "--sessions", "2"]), /per creation residue/);
	assert.throws(() => options(["capture", "seed/ball-drop", "--pending", "--sessions", "2"]), /per creation residue/);
	assert.throws(() => options(["capture", "seed/ball-drop", "--creation-residue", "0", "--sessions", "9"]), /--sessions must be 1 through 8/);
	assert.throws(() => options(["capture", "seed/ball-drop", "--solver", "nextgen", "--solver-trace", "x", "--creation-residue", "0", "--sessions", "2"]), /per creation residue/);
	assert.equal(options(["perf", "perf/pile-10"])["birth-witness"], undefined);
	// --pending keeps existing fixtures without a witness unless the witness is asked for by name.
	assert.equal(options(["capture"]).requestedBirthWitness, false);
	assert.equal(options(["capture", "--birth-witness"]).requestedBirthWitness, true);
	assert.throws(() => options(["capture", "seed/ball-drop", "--birth-witness", "--no-birth-witness"]), /no-birth-witness/);
	assert.throws(() => options(["run", "--no-birth-witness"]), /no-birth-witness/);
	assert.equal(regression({ name: "x", status: "error", error: "missing birth witness" }, { matched: [], gaps: {} }, true), false);
});

test("loopback --sessions keeps the residue pair with the most cold sessions and refuses scenes of one role", () => {
	assert.equal(residueKey(["server"], { birth: { server: { sceneDgt: 2 / 240 } } }), "2");
	assert.equal(residueKey(["server", "client"], { birth: { server: { sceneDgt: 6 / 240 }, client: { sceneDgt: 5 / 240 } } }), "2/1");
	assert.equal(residueKey(["server", "client"], { birth: { server: { sceneDgt: 6 / 240 } } }), null);
	// Only a set whose first take is cold counts as a session: not one from before takes kept their order, nor one after another scene.
	assert.equal(coldFirst({ ordinal: 0, previousSource: null }), true);
	assert.equal(coldFirst(undefined), false);
	assert.equal(coldFirst({ ordinal: 0, previousSource: "another scene" }), false);
	assert.equal(coldFirst({ ordinal: 1, previousSource: null }), false);
	const onRecord = { "2/1": ["a"], "1/0": ["b", "c"], "3/3": ["d", "e"] };
	const recorded = (s, count, cache, key) => onRecord[key] ?? [];
	assert.deepEqual(loopbackResidues({}, 2, "cache", true, 2, recorded), { key: "1/0", sets: ["b", "c"] });
	assert.deepEqual(loopbackResidues({}, 2, "cache", true, 2, () => []), { key: null, sets: [] });
	// A scene of one role takes --creation-residue instead; nothing is captured.
	assert.throws(() => captureLoopbackSessions([{ name: "seed/ball-drop", context: "server" }], { sessions: 2 }, "unused"), /per creation residue/);
	assert.throws(() => captureLoopbackSessions([], { sessions: 2 }, "unused"), /per creation residue/);
	// Without the birth witness no session would ever count, so it refuses before spending one.
	assert.throws(() => captureLoopbackSessions([{ name: "loopback-ownership/auto-owner-timing", context: "loopback" }], { sessions: 2 }, "unused"), /birth witness/);
});

test("run.mjs options come from one sorted table: flags, values, handlers, ranges and options before the verb", async () => {
	const { optionTable } = await import("./run.mjs");
	const names = optionTable.map(row => row.name);
	// (one row per option, in name order, so changes adding options touch different lines)
	assert.deepEqual(names, [...new Set(names)].sort());
	assert.ok(optionTable.every(row => row.arity === 0 || row.arity === 1));
	const opts = options(["--solver", "nextgen", "run", "seed/ball-drop", "--takes", "3", "--sweep-env", "R_ENGINE_A=1", "--sweep-env", "R_ENGINE_B=1", "--fg"]);
	assert.equal(opts.solver, "nextgen");
	assert.equal(opts.takes, 3);
	assert.equal(opts.workers, 4);
	assert.equal(opts.fg, true);
	assert.deepEqual(opts.names, ["seed/ball-drop"]);
	assert.deepEqual(opts.sweepEnv, ["R_ENGINE_A=1", "R_ENGINE_B=1"]);
	assert.throws(() => options(["run", "--takes", "1"]), /--takes must be 2 through 100/);
	assert.throws(() => options(["run", "--json"]), /Invalid or incomplete option --json/);
	assert.throws(() => options(["run", "--constructor"]), /Invalid or incomplete option --constructor/);
});

test("capture --solver-trace records server scenes at one residue and never publishes truth", () => {
	const traced = options(["capture", "drop/block-flat-low", "--solver-trace", "out", "--creation-residue", "0"]);
	assert.equal(traced.solver, "nextgen");
	assert.equal(traced["birth-witness"], true);
	assert.equal(traced.creationResidue, 0);
	for (const argv of [["capture", "--solver-trace", "out"], ["capture", "x", "--solver-trace", "out", "--solver", "legacy"],
		["capture", "x", "--solver-trace", "out", "--creation-residue", "0,1"], ["run", "x", "--solver-trace", "out"],
		["capture", "x", "--solver-trace", "out", "--no-birth-witness"]])
		assert.throws(() => options(argv), /solver-trace/);
	// A traced take records the world tick its scene joined, relative to PH1, from the birth witness.
	const g = 196.2, state = (x, vy) => ({ g, p: [x, 100, 16384], v: [15, vy, 0] });
	const witness = { version: 2, signal: "Heartbeat", born: state(0, 0), ph0: state(0, 0), ph1: state(2 / 16, -2 * g / 240),
		setupPosts: 0, preGravity: g, dt: 1 / 120, sceneDgt: "0.31666668225079775" };
	const birth = traceBirth(witness);
	assert.equal(birth.ticks, 2); assert.equal(birth.worldPhase, 0); assert.equal(birth.ph1Dt, 1 / 120);
	assert.equal(traceBirth(null), null);
	assert.equal(traceBirth({ version: 2 }).ticks, null);
});

test("an empty solver trace names its cause: nothing solved when the flags read back True, else the switch", () => {
	const tag = "drop/x take 0 attempt 1", log = flags => [`1 4 x [FLog::CreatorOutput] PHX ${tag} ARMED ${flags}`, `PHX ${tag} BEGIN`, `PHX ${tag} END`];
	assert.match(emptyTrace(tag, log("True True")), /solved no island with contact or joint rows/);
	assert.match(emptyTrace(tag, log("true true")), /solved no island/);
	assert.match(emptyTrace(tag, log("True False")), /read back True False: setfflag did not switch/);
	assert.match(emptyTrace(tag, log("unreadable unreadable")), /setfflag did not switch/);
	assert.match(emptyTrace(tag, [`PHX ${tag} BEGIN`]), /read back nothing: setfflag did not switch/);
	// Another take's marker does not count for this one.
	assert.match(emptyTrace(tag, ["PHX drop/x take 1 attempt 1 ARMED True True"]), /read back nothing/);
});

test("a traced take says whether it ran the untraced takes' physics, and warns where it left them", () => {
	assert.equal(agreementText(null), "no untraced truth to compare");
	assert.equal(agreementText({ compared: 0, residue: 2 }), "no untraced take at residue 2 to compare");
	assert.equal(agreementText({ compared: 2, residue: 1, matches: 2 }), "matches untraced take 2 bit for bit");
	assert.match(agreementText({ compared: 2, residue: 1, firstDifference: { take: 1, frame: 13, label: "Ballast", field: "py" } }),
		/^WARNING: .*take 1, from PH 13, Ballast py/);
	assert.match(agreementText({ error: "capture and checkout keys differ" }), /not compared .*keys differ/);
});

test("setup frames spent in part-making Async calls are attributed to each call and replayed after it", () => {
	const t0 = 7, dt = 1/60, at = n => String(t0 + n * dt);
	const witness = { setupPosts: 3, sceneDgt: at(0), setupTimes: [at(1), at(2), at(3)] };
	// Floor and BallHull enter before any frame passes; LHull returns at once, LPrecise three frames later.
	const strings = ["Part", "Floor", "MeshPart", "LHull", "BallHull", "LPrecise", "BallPrecise"];
	const times = [at(0), at(3)];
	const rows = [[1,1,0,1,1,2], [1,3,0,1,1,2], [2,1,0,1,1,5], [3,3,0,1,3,4], [2,3,0,1,1,5], [4,1,0,2,1,7], [5,3,0,2,3,6], [4,3,0,2,1,7]];
	assert.deepEqual(setupYields(witness, [strings, times, rows]), [0, 3]);
	assert.deepEqual(setupYields({ setupPosts: 0 }, null), []);
	// Frames spent anywhere but such a call (here before the first part) leave the setup unattributed.
	assert.equal(setupYields(witness, [strings, [at(0), at(2)], rows]), null);
	assert.equal(setupYields({ ...witness, setupTimes: undefined }, [strings, times, rows]), null);
	// A MeshPart made through a constructor is no Async call.
	assert.equal(setupYields(witness, [strings, times, [...rows.slice(0, 5), [5,2,0,2,3,6], ...rows.slice(5)]]), null);

	const scene = 'local a = AssetService:CreateMeshPartAsync(Content.fromObject(m), { CollisionFidelity = f })\nlocal ok, holed = pcall(plate.SubtractAsync, plate, { cutter })\nlocal u = x.y:UnionAsync()';
	assert.equal(setupYieldReplay(scene, [0, 0]), scene);
	const replay = setupYieldReplay(scene, [0, 3, 1]);
	assert.match(replay, /__PhysicsYields, __PhysicsCall = \{0, 3, 1\}, 0/);
	assert.match(replay, /local a = __PhysicsYielding\(AssetService\.CreateMeshPartAsync\)\(AssetService, Content\.fromObject\(m\)/);
	assert.match(replay, /pcall\(__PhysicsYielding\(plate\.SubtractAsync\), plate, \{ cutter \}\)/);
	assert.match(replay, /local u = __PhysicsYielding\(x\.y\.UnionAsync\)\(x\.y\)/);
});

test("a long birth witness's sample strings come back in pages and join exactly", async () => {
	const samples = "1.25,2,3 ".repeat(20000), control = "4,5 ".repeat(30000);
	const pages = [...samples.match(/[^]{1,65536}/g), ...control.match(/[^]{1,65536}/g)];
	const first = samples.match(/[^]{1,65536}/g).length;
	const info = { birth: { version: 2, controlReadings: { ph0: {} } },
		birthPaged: [{ field: "samples", first: 1, count: first }, { field: "controlReadings.samples", first: first + 1, count: pages.length - first }] };
	await joinBirthPages(info, async i => pages[i - 1]);
	assert.equal(info.birth.samples, samples);
	assert.equal(info.birth.controlReadings.samples, control);
	assert.equal(info.birthPaged, undefined);
	await assert.rejects(joinBirthPages({ birth: {}, birthPaged: [{ field: "samples", first: 1, count: 2 }] }, async i => i === 1 ? "x" : null), /page 2/);
	await assert.rejects(joinBirthPages({ birth: { samples: "kept" }, birthPaged: [{ field: "samples", first: 1, count: 1 }] }, async () => "x"), /target/);
});

test("packed fixture fields are lowercase base32 text that round-trips every byte", () => {
	for (const length of [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 31, 32, 33, 1000]) {
		const bytes = Buffer.from(Array.from({ length }, (_, i) => (i * 151 + 7) & 255));
		const text = base32(bytes);
		assert.match(text, /^[a-z2-7]*$/);
		assert.equal(text.length, Math.ceil(length * 8 / 5));
		assert.deepEqual(fromBase32(text), bytes);
	}
	assert.throws(() => fromBase32("A"), /invalid base32/);
	assert.throws(() => fromBase32("ab"), /invalid base32/);
	const raw = { format: 1, columns: [[1.5, 2.5, 3.5]], takes: [] };
	const stored = JSON.parse(serializeFixture(raw));
	assert.equal(stored.textEncoding, "base32");
	assert.match(stored.floatColumns, /^[a-z2-7]+$/);
	assert.deepEqual(expandFixture(stored), expandFixture(JSON.parse(serializeFixture(raw))));
	assert.throws(() => expandFixture({ ...stored, textEncoding: "base91" }), /text encoding base91/);
});

test("a scene that stays diverged regresses when its peak error doubles past a floor or it diverges earlier", () => {
	const row = (name, status, frame, position, rotation, extra = {}) => ({ name, status, first: frame == null ? null : { frame }, max: { position, rotation }, ...extra });
	const base = [row("a/jump", "diverged", 10, 0.047, 1), row("a/noise", "diverged", 10, 0.01, 1), row("a/tail", "diverged", 10, 1, 1),
		row("a/turn", "diverged", 10, 0.2, 2), row("a/match", "exact", null, 0, 0), row("a/short", "diverged", 10, 0.1, 1, { timeCoverage: "partial" }),
		row("a/gone", "diverged", 10, 0.1, 1)];
	const candidate = [row("a/jump", "diverged", 10, 1.71, 1), row("a/noise", "diverged", 10, 0.05, 1), row("a/tail", "diverged", 12, 1.9, 1),
		row("a/turn", "diverged", 8, 0.2, 6), row("a/match", "diverged", 3, 0.2, 1), row("a/short", "diverged", 10, 0.9, 1),
		row("a/new", "diverged", 1, 9, 9)];
	assert.deepEqual(regressions(candidate, base).map(r => [r.name, r.kind]), [
		["a/jump", "peak position"], ["a/match", "lost match"], ["a/turn", "earlier divergence"], ["a/turn", "peak rotation"]]);
	assert.deepEqual(regressionLines(regressions(candidate, base)).slice(0, 2), ["a/jump: peak position 0.0470 → 1.71", "a/match: lost match exact → diverged"]);
	// (the same coverage on both sides, so a peak over a shorter window is never compared)
	assert.equal(regressions([row("a/short", "diverged", 10, 0.9, 1, { timeCoverage: "partial" })], base)[0].kind, "peak position");
});

test("a package explains a regression by scene or by scene and kind", () => {
	const found = [{ name: "a/jump", kind: "peak position" }, { name: "a/jump", kind: "peak rotation" }, { name: "a/turn", kind: "earlier divergence" }, { name: "a/walk", kind: "lost match" }];
	assert.deepEqual(explainedRegressions(found, "# CORE: the turn rate\r\na/turn\na/jump: peak rotation  # the yaw\n\n"), ["a/jump: peak rotation", "a/turn: earlier divergence"]);
});

test("regressions.mjs exits 1 only for an unexplained regression, takes a batch's explained files, and exits 2 when it cannot compare", () => {
	const dir = fs.mkdtempSync(path.join(os.tmpdir(), "regressions-cli-"));
	try {
		const row = (name, position) => ({ name, status: "diverged", first: { frame: 10 }, max: { position, rotation: 1 } });
		const board = (file, rows, extra = {}) => { const p = path.join(dir, file); fs.writeFileSync(p, JSON.stringify({ solver: "nextgen", studio: "0.749", scoreVersion: 3, rows, ...extra })); return p; };
		const base = board("base.json", [row("a/one", 0.05), row("a/two", 0.05)]);
		const candidate = board("candidate.json", [row("a/one", 2), row("a/two", 2)]);
		const why = (file, text) => { const p = path.join(dir, file); fs.writeFileSync(p, text); return p; };
		const cli = (...args) => spawnSync(process.execPath, [path.join(here, "regressions.mjs"), ...args], { encoding: "utf8" });
		assert.equal(cli(base, base).status, 0);
		assert.equal(cli(base, candidate).status, 1);
		assert.equal(cli(base, candidate, "--explained", why("one.txt", "a/one\n")).status, 1);
		const both = cli(base, candidate, "--explained", why("one.txt", "a/one\n"), "--explained", why("two.txt", "a/two: peak position\n"));
		assert.equal(both.status, 0, both.stdout + both.stderr);
		assert.match(both.stdout, /2 regressions, 0 unexplained/);
		// A scorer change, another solver or a missing file is no regression: the train must not revert on it.
		for (const args of [[base, board("v4.json", [row("a/one", 2)], { scoreVersion: 4 })], [base, board("legacy.json", [], { solver: "legacy" })],
			[base, path.join(dir, "missing.json")], [base, candidate, "--explained", path.join(dir, "missing.txt")], [base, candidate, "--explained"],
			// a profile board (here fluid forces) against the default board
			[base, board("fluid.json", [row("a/one", 2)], { startup: { setting: "Enabled", radius: null, fluid: "Experimental" } })]]) {
			const run = cli(...args);
			assert.equal(run.status, 2, run.stderr);
			assert.match(run.stderr, /not compared/);
		}
	} finally {
		fs.rmSync(dir, { recursive: true, force: true });
	}
});

test("a loopback remote view is inferred from its lag, kept out of the exact comparison, and checked against the band", async () => {
	const { remoteViews, scoreRemoteViews } = await import("./remote-band.mjs");
	const { withSamplesFrom } = await import("./trace.mjs");
	const frames = 60, scene = { name: "test/remote", context: "loopback", frames, tags: new Set() };
	// The server simulates Body, moving 0.1 stud a frame from frame 5; a client shows it `lag` frames late.
	const x = f => Math.max(0, f - 5) * 0.1;
	const trace = at => {
		const rows = new Map();
		for (let f = 0; f <= frames; f++) rows.set(f, [at(f), 3, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0]);
		return { items: new Map([["Body", { kind: "f", rows }]]) };
	};
	const server = trace(x), late = lag => trace(f => x(Math.max(0, f - lag)));
	const decoded = { server: [server, server], client: [late(7), late(8)] };
	const views = remoteViews(scene, decoded);
	assert.deepEqual(Object.keys(views.labels), ["Body"]);
	assert.equal(views.remote.server.size, 0);
	const remote = [...views.remote.client.get("Body")].sort((a, b) => a - b);
	assert.equal(remote[0], 6); // (the first frame the views part: the client still holds the spawn pose)
	assert.deepEqual(views.labels.Body[0].lags.filter(l => l.measured).map(l => l.lag).filter((v, i, a) => a.indexOf(v) === i), [7]);
	const band = { server: { lo: 14, hi: 25 }, client: { lo: 5, hi: 10 } };
	// r-engine showing the body 7 frames late is within the band; showing it at once (no receive buffer) is not.
	const within = scoreRemoteViews(scene, views, decoded, { server, client: late(7) }, band);
	assert.equal(within.row.status, "pass");
	assert.deepEqual(within.row, { status: "pass", bodies: 1, frames: remote.length });
	assert.deepEqual(within.sides.client.bodies.Body.owner, [[6, "server"]]);
	const instant = scoreRemoteViews(scene, views, decoded, { server, client: server }, band);
	assert.equal(instant.row.status, "fail");
	assert.equal(instant.sides.client.status, "outside");
	assert.ok(instant.sides.client.bodies.Body.worst.distance > 0.4);
	// No measured band in a direction fails that direction's views.
	assert.equal(scoreRemoteViews(scene, views, decoded, { server, client: late(7) }, { server: band.server, client: null }).row.status, "fail");
	// Masking: r-engine's and every take's remote samples become the first take's; the rest and the original stay.
	const rEngine = late(0), masked = withSamplesFrom(rEngine, decoded.client[0], views.remote.client, frames);
	assert.equal(masked.items.get("Body").rows.get(20)[0], x(13));
	assert.equal(masked.items.get("Body").rows.get(4)[0], rEngine.items.get("Body").rows.get(4)[0]);
	assert.equal(rEngine.items.get("Body").rows.get(20)[0], x(20));
});

test("a loopback row whose remote views leave their band regresses", () => {
	const row = band => ({ name: "a/loop", status: "diverged", first: { frame: 10 }, max: { position: 1, rotation: 1 }, ...(band ? { remoteBand: { status: band, bodies: 1, frames: 40 } } : {}) });
	assert.deepEqual(regressions([row("fail")], [row("pass")]).map(r => [r.kind, r.base, r.candidate]), [["remote band", "pass", "fail"]]);
	assert.equal(regressions([row("pass")], [row("fail")]).length, 0);
	assert.equal(regressions([row(null)], [row("pass")]).length, 0);
});

test("a loopback body's frames with no owner are counted, and a scene's owner note names one", async () => {
	const { remoteViews, unknownOwners } = await import("./remote-band.mjs");
	const frames = 40, scene = { name: "test/unknown", context: "loopback", frames, tags: new Set() };
	const x = f => Math.max(0, f - 5) * 0.1;
	const trace = (at, notes = []) => {
		const rows = new Map();
		for (let f = 0; f <= frames; f++) rows.set(f, [...at(f), 0, 0, 0, 1, 0, 0, 0, 0, 0, 0]);
		return { items: new Map([["Body", { kind: "f", rows }]]), notes: new Map(notes.length ? [["owner:Body", notes]] : []) };
	};
	// The client shows the server's body 7 frames late, then from frame 25 somewhere no lag explains.
	const server = notes => trace(f => [x(f), 3, 0], notes);
	const client = trace(f => f < 25 ? [x(Math.max(0, f - 7)), 3, 0] : [x(f), 8, 0]);
	const plain = remoteViews(scene, { server: [server()], client: [client] });
	// (frame 25 itself fits a lag: its 5-stud jump widens that frame's match tolerance by half a step)
	assert.deepEqual(unknownOwners(plain), { frames: 15, bodies: { Body: 15 } });
	assert.equal(Math.max(...plain.remote.client.get("Body")), 24);
	const noted = remoteViews(scene, { server: [server([{ frame: 25, value: "server" }])], client: [client] });
	assert.equal(unknownOwners(noted), null);
	assert.equal(Math.max(...noted.remote.client.get("Body")), 40);
	assert.equal(noted.labels.Body[0].owner[30], "server");
	const none = remoteViews(scene, { server: [server([{ frame: 25, value: "none" }])], client: [client] });
	assert.equal(unknownOwners(none), null);
	assert.equal(Math.max(...none.remote.client.get("Body")), 24);
});

test("a peak over a shorter window than the base's still regresses; one over a longer window is not compared", () => {
	const row = (coverage, position) => ({ name: "a/x", status: "diverged", first: { frame: 5 }, max: { position, rotation: 0 }, ...(coverage ? { timeCoverage: coverage } : {}) });
	assert.equal(regressions([row("partial", 1)], [row(null, 0.1)]).length, 1);
	assert.equal(regressions([row(null, 1)], [row("partial", 0.1)]).length, 0);
});

test("a scene whose truth or source changed between the boards is not compared", () => {
	const row = (sha, source, position) => ({ name: "a/x", status: "diverged", source, reference: { sha256: sha }, first: { frame: 5 }, max: { position, rotation: 0 } });
	assert.equal(regressions([row("t1", "s", 1)], [row("t1", "s", 0.1)]).length, 1);
	assert.equal(regressions([row("t2", "s", 1)], [row("t1", "s", 0.1)]).length, 0);
	assert.equal(regressions([row("t1", "s2", 1)], [row("t1", "s", 0.1)]).length, 0);
});

test("two partial rows compare peaks only when the candidate scored no more of the run than the base", () => {
	const row = (seconds, position) => ({ name: "drop/x", status: "diverged", timeCoverage: "partial", first: { frame: 5 }, max: { position, rotation: 0 }, sides: { server: { alignment: { coverage: "partial", commonSeconds: seconds } } } });
	const longer = regressions([row(0.7083, 0.904)], [row(0.2083, 0.062)]);
	assert.equal(longer.length, 0);
	assert.deepEqual(longer.notComparable.map(r => r.kind), ["peak position"]);
	assert.equal(regressions([row(0.1833, 1.71)], [row(0.1833, 0.047)]).length, 1);
	assert.equal(regressions([row(0.1, 1.71)], [row(0.1833, 0.047)]).length, 1);
});

test("peaks compare group by group over the spans both boards scored", () => {
	const group = (key, seconds, position) => ({ scheduleKey: "s", worldPhase: key, ticks: 4, result: { alignment: { commonSeconds: seconds }, max: { position, rotation: 0 } } });
	const row = (groups, position) => ({ name: "drop/y", status: "diverged", timeCoverage: "partial", first: { frame: 8 }, max: { position, rotation: 0 },
		sides: { server: { alignment: { commonSeconds: groups[0].result.alignment.commonSeconds }, max: { position, rotation: 0 }, birthPhase: { groups } } } });
	// (two groups scored to frame 42 instead of 12: their 8.5-stud peaks lie where the base never scored)
	const base = row([group("a", 0.183, 0.0545), group("b", 0.212, 0.0579), group("c", 0.208, 0.0613)], 0.0613);
	const longer = regressions([row([group("a", 0.183, 0.0545), group("b", 0.713, 8.26), group("c", 0.708, 8.52)], 8.52)], [base]);
	assert.equal(longer.length, 0);
	assert.equal(longer.notComparable.length, 1);
	// (the same spans: a real rise)
	assert.equal(regressions([row([group("a", 0.183, 0.9), group("b", 0.212, 0.0579), group("c", 0.208, 0.0613)], 0.9)], [base])[0].kind, "peak position");
});

test("nothing is measured on the frame clock until it has run 24 frames after the SCALE reply", async t => {
	t.mock.method(fs, "writeFileSync", () => {});
	const calls = [];
	const sim = { async run(_role, program) {
		if (/request\.Name = "SCALE/.test(program)) { calls.push("scale"); return "DONE\tok"; }
		if (program === settleScript) { calls.push("settle"); return String(settleFrames / 60); }
		calls.push("probe");
		return { frames: [] };
	} };
	await assert.rejects(selectClock(sim, 0, "unused", false), /Frame clock rejected/);
	assert.deepEqual(calls.slice(0, 3), ["scale", "settle", "probe"]);
	// (a settle that returns early stops the selection before any probe)
	calls.length = 0;
	const short = { async run(role, program) { return program === settleScript ? "0.25" : sim.run(role, program); } };
	await assert.rejects(selectClock(short, 0, "unused", false), /did not run 24 frames after SCALE/);
	assert.deepEqual(calls, ["scale"]);
});

test("a take is checked against the leader's frame log as soon as it finishes", async () => {
	const root = fs.mkdtempSync(path.join(os.tmpdir(), "r-engine-physics-take-clock-"));
	const file = path.join(root, "frames.csv");
	try {
		fs.writeFileSync(file, "scale,arm,-1\n");
		const peer = [
			'const lines = require("node:readline").createInterface({input:process.stdin});',
			'console.log(JSON.stringify({type:"ready"}));',
			'lines.on("line", line => { const r = JSON.parse(line);',
			' if (r.stop) { console.log(JSON.stringify({type:"stopped",success:true})); lines.close(); process.stdin.destroy(); return; }',
			' console.log(JSON.stringify({type:"completed",client:1,value:"take"})); });',
		].join("\n");
		const sim = session(process.execPath, ["-e", peer], root);
		try {
			await sim.ready;
			assert.equal(await sim.run(1, "first"), "take");
			sim.checkClock();
			// (the leader waited out a frame during the next take; the 1 s monitor has not looked yet)
			const pending = sim.run(1, "second");
			fs.appendFileSync(file, "lockstep_late,143,30000,0\n");
			assert.equal(await pending, "take");
			assert.throws(() => sim.checkClock(), e => e.clockLost === "lockstep_late,143,30000,0" && e.sessionLost === true);
		} finally {
			await assert.rejects(sim.close(), e => e.clockLost === "lockstep_late,143,30000,0");
		}
	} finally {
		fs.rmSync(root, { recursive: true, force: true });
	}
});

test("a group aligned differently on the two boards is not compared for divergence or peaks", () => {
	const steps = "matching measured physics steps", time = "measured physics time";
	const group = (phase, method, coverage, first, position, seconds = 2.367) => ({ worldPhase: phase, ticks: 4 + phase, scheduleKey: "s",
		result: { first: { frame: first }, max: { position, rotation: 0 }, alignment: { method, coverage, commonSeconds: seconds, lastGridFrame: 142 } } });
	const row = (groups, first, position) => ({ name: "drop/ball-scale-corner", status: "diverged", first: { frame: first }, max: { position, rotation: 0 },
		sides: { server: { birthPhase: { groups } } } });
	// (CORE q2 gate: phases 1 and 2 aligned by physics time, partly, on the base and by matching steps on the candidate)
	const base = row([group(0, steps, "full", 6, 0.08), group(1, time, "partial", 8, 0.07), group(2, time, "partial", 8, 0.07), group(3, steps, "full", 6, 0.08)], 6, 0.08);
	const candidate = row([group(0, steps, "full", 6, 0.08), group(1, steps, "full", 5, 0.9, 2.375), group(2, steps, "full", 5, 0.9, 2.375), group(3, steps, "full", 6, 0.08)], 5, 0.9);
	const found = regressions([candidate], [base]);
	assert.equal(found.length, 0);
	assert.deepEqual(found.notComparable.map(r => [r.kind, r.reason]), [["earlier divergence", "alignment"], ["peak position", "alignment"]]);
	// (scored alike, the same move is a regression)
	const moved = row([group(0, steps, "full", 4, 0.08), group(1, time, "partial", 8, 0.07), group(2, time, "partial", 8, 0.07), group(3, steps, "full", 6, 0.08)], 4, 0.08);
	assert.deepEqual(regressions([moved], [base]).map(r => [r.kind, r.base, r.candidate]), [["earlier divergence", 6, 4]]);
});

test("each not-comparable change says what the groups aligned alike did", () => {
	const steps = "matching measured physics steps", time = "measured physics time";
	const group = (phase, method, coverage, first, position) => ({ worldPhase: phase, ticks: 4 + phase, scheduleKey: "s",
		result: { first: { frame: first }, max: { position, rotation: 0 }, alignment: { method, coverage, commonSeconds: 2, lastGridFrame: 142 } } });
	const row = (name, groups, first, position) => ({ name, status: "diverged", first: { frame: first }, max: { position, rotation: 0 }, sides: { server: { birthPhase: { groups } } } });
	const base = [row("a/still", [group(0, steps, "full", 6, 0.08), group(1, time, "partial", 8, 0.07)], 6, 0.08),
		row("a/moved", [group(0, steps, "full", 6, 0.08), group(1, time, "partial", 8, 0.07)], 6, 0.08),
		row("a/none", [group(1, time, "partial", 13, 0.07)], 13, 0.07)];
	const candidate = [row("a/still", [group(0, steps, "full", 6, 0.08), group(1, steps, "full", 5, 0.07)], 5, 0.08),
		row("a/moved", [group(0, steps, "full", 6, 0.0800001), group(1, steps, "full", 5, 0.9)], 5, 0.9),
		row("a/none", [group(1, steps, "full", 1, 0.07)], 1, 0.07)];
	assert.deepEqual(notComparableLines(regressions(candidate, base).notComparable), [
		"a/moved: earlier divergence 6 → 5 (not comparable: alignment); 1 of 2 groups aligned alike, unchanged",
		"a/moved: peak position 0.0800 → 0.900 (not comparable: alignment); 1 of 2 groups aligned alike, moved: server wp0 0.0800 → 0.0800 (Δ 1.0e-7)",
		"a/none: earlier divergence 13 → 1 (not comparable: alignment); no group aligned alike on both boards",
		"a/still: earlier divergence 6 → 5 (not comparable: alignment); 1 of 2 groups aligned alike, unchanged"]);
});

test("the score cache stays off where a run must score from scratch, and keys a row on everything that can change it", async () => {
	const { rEngineEnvironment, sceneKey, scoreCacheOff, scorerDigest } = await import("./score-cache.mjs");
	assert.equal(scoreCacheOff({}, {}), null);
	for (const [opts, env] of [[{}, { AV_SCORE_CACHE: "0" }], [{ ci: true }, {}], [{ capture: true }, {}], [{ perf: true }, {}],
		[{}, { GATE_EXPLAINED: "why.txt" }], [{}, { AV_MERGE_TRAIN_CARGO_FREE: "1" }], [{}, { AV_MERGETRAIN: "1" }]]) assert.ok(scoreCacheOff(opts, env), JSON.stringify([opts, env]));
	assert.deepEqual(rEngineEnvironment({ R_ENGINE_B: "2", PATH: "x", R_ENGINE_A: "1" }), [["R_ENGINE_A", "1"], ["R_ENGINE_B", "2"]]);

	const scene = (name, text) => ({ name, context: "server", frames: 60, hash: "h-" + name, text });
	const ref = (hash, archived) => ({ hash, ...(archived === undefined ? {} : { archivedFile: "object", archivedBuf: archived }) });
	const base = sceneKey(scene("a/one", "x"), ["run"], ref("t1"));
	assert.equal(sceneKey(scene("a/one", "x"), ["run"], ref("t1")), base);
	for (const other of [sceneKey(scene("a/one", "y"), ["run"], ref("t1")), sceneKey(scene("a/one", "x"), ["run2"], ref("t1")),
		sceneKey(scene("a/one", "x"), ["run"], ref("t2")), sceneKey(scene("a/two", "x"), ["run"], ref("t1")),
		sceneKey(scene("a/one", "x"), ["run"], ref("t1", Buffer.from("full"))), sceneKey(scene("a/one", "x"), ["run"], ref("t1", null))]) assert.notEqual(other, base);
	assert.notEqual(sceneKey(scene("a/one", "x"), ["run"], ref("t1", Buffer.from("full"))), sceneKey(scene("a/one", "x"), ["run"], ref("t1", null)));
	assert.equal(sceneKey(scene("a/one", "x"), ["run"], { readErr: new Error("EACCES") }), null);

	// A scene or truth edit is not a scorer change: only the modules and Luau helpers beside run.mjs are.
	const dir = fs.mkdtempSync(path.join(os.tmpdir(), "score-cache-"));
	try {
		fs.mkdirSync(path.join(dir, "scenarios"));
		fs.writeFileSync(path.join(dir, "run.mjs"), "1");
		fs.writeFileSync(path.join(dir, "prelude.luau"), "1");
		fs.writeFileSync(path.join(dir, "scenarios", "a.luau"), "1");
		const before = scorerDigest(dir);
		fs.writeFileSync(path.join(dir, "scenarios", "a.luau"), "2");
		assert.equal(scorerDigest(dir), before);
		fs.writeFileSync(path.join(dir, "prelude.luau"), "2");
		assert.notEqual(scorerDigest(dir), before);
	} finally {
		fs.rmSync(dir, { recursive: true, force: true });
	}
});

test("a board scored from the score cache is byte-identical to one scored from scratch", (t) => {
	const rEngine = process.env.R_ENGINE_BIN || path.join(here, "../../target/release", process.platform === "win32" ? "r-engine.exe" : "r-engine");
	if (!fs.existsSync(rEngine)) return t.skip("set R_ENGINE_BIN to a built r-engine");
	const names = ["core-review/world-roots-client", "events/explosion-extent", "events/touch-mute", "filters/anchored-touch-tangency",
		"nextgen-edge/density-minimum", "nextgen-edge2/recover-pose-nan", "measure-constraints/spring-rate-sweep", "shapes/cylinder-on-cylinder"];
	const dir = fs.mkdtempSync(path.join(os.tmpdir(), "score-cache-board-"));
	try {
		const env = Object.fromEntries(Object.entries(process.env).filter(([k]) => !/^GATE_|^AV_MERGE_?TRAIN|^AV_SCORE_CACHE/i.test(k)));
		const board = (arm, extra) => {
			const run = spawnSync(process.execPath, [path.join(here, "run.mjs"), "run", "--solver", "nextgen", ...names, "--r-engine", rEngine, "--out", path.join(dir, arm)],
				{ encoding: "utf8", env: { ...env, AV_SCORE_CACHE_DIR: path.join(dir, "cache"), AV_SCORE_PACK_DIR: path.join(dir, "pack"), AV_BOARD_POOL_DIR: path.join(dir, "pool"), ...extra } });
			assert.equal(run.status, 0, run.stdout + run.stderr);
			return { out: run.stdout, json: fs.readFileSync(path.join(dir, arm, "scoreboard.json")), md: fs.readFileSync(path.join(dir, arm, "scoreboard.md")) };
		};
		// (AV_BOARD_FAST=0: the board as it ran before the pool, the Pass 1 skip, the board store and the row store in memory)
		const fresh = board("fresh", { AV_SCORE_CACHE: "0", AV_BOARD_FAST: "0" }), fast = board("fast", { AV_SCORE_CACHE: "0" }), filled = board("filled", {}), cached = board("cached", {});
		assert.doesNotMatch(fresh.out + filled.out, /reused/);
		assert.match(cached.out, new RegExp(`${names.length} of ${names.length} scenes reused`));
		for (const other of [fast, filled, cached]) {
			assert.ok(other.json.equals(fresh.json), "scoreboard.json differs");
			assert.ok(other.md.equals(fresh.md), "scoreboard.md differs");
		}
	} finally {
		fs.rmSync(dir, { recursive: true, force: true });
	}
});

test("the landing canary's scene lists select existing scenes that have truth for their solver", async () => {
	const { options, sceneList } = await import("./run.mjs");
	for (const [list, truthRoot] of [["nextgen.txt", path.join(here, "expected", "nextgen")], ["legacy.txt", path.join(here, "expected")]]) {
		const file = path.join(here, "canary", list);
		const names = sceneList(file);
		assert.equal(new Set(names).size, names.length, list + " lists a scene twice");
		assert.deepEqual(options(["run", "--scenes", file, "seed/ball-drop"]).names, [...names, "seed/ball-drop"]);
		for (const name of names) {
			assert.ok(fs.existsSync(path.join(here, "scenarios", name + ".luau")), `${list}: no scene ${name}`);
			assert.ok(fs.existsSync(path.join(truthRoot, name + ".json")), `${list}: ${name} has no truth for this solver`);
		}
	}
	const empty = path.join(os.tmpdir(), `canary-empty-${process.pid}.txt`);
	fs.writeFileSync(empty, "# nothing\n\n");
	try { assert.throws(() => sceneList(empty), /lists no scenes/); } finally { fs.rmSync(empty, { force: true }); }
});

test("clusters group diverged rows by their first departure and count the plan's metrics", () => {
	const row = (name, status, first, peak = 1, extra = {}) => ({ name, context: "server", status, tags: [], first, max: { position: peak }, ...extra });
	const creep = frame => ({ side: "server", frame, label: "Box", field: "vy", rEngine: -0.00327082, roblox: [0, 0] });
	const rows = [
		row("drop/a", "diverged", creep(1)),
		row("friction/b", "diverged", creep(1)),
		row("fuzz/c", "diverged", creep(1)),
		row("drop/d", "diverged", { side: "server", frame: 1, label: "Box", field: "py", rEngine: 0.5, roblox: [0.50000006] }, 5e-4),
		row("measure-constraints/e", "diverged", { side: "server", frame: 30, label: "Arm2", field: "pose and velocities",
			rEngine: [0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0.25, 0], roblox: [[0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0.5, 0]], outside: ["wy"] }),
		row("events/f", "diverged", { side: "server", frame: 4, label: "touch", field: "events", rEngine: "missing", roblox: ["began"] }),
		row("gravity/g", "exact", null),
		row("friction/h", "within-spread", null),
	];
	assert.equal(ulp32(1), 2 ** -23);
	const pose = firstDeparture(rows[4]);
	assert.deepEqual([pose.component, pose.rEngine, pose.studio, pose.delta], ["wy", 0.25, 0.5, -0.25]);
	assert.equal(sizeClass(pose), "d >= 0.1");
	assert.equal(sizeClass(firstDeparture(rows[3])), "1 ulp");
	assert.equal(firstDeparture(rows[5]).delta, null);
	assert.equal(valueKey(firstDeparture(rows[3])), null, "ulp noise never makes a value cluster");
	const { clusters, entries } = clusterBoard(rows);
	assert.equal(entries.length, 6);
	assert.equal(clusters[0].kind, "value");
	assert.deepEqual(clusters[0].rows.map(e => e.name), ["drop/a", "friction/b", "fuzz/c"]);
	assert.equal(clusters[0].signature, "frame 1 · vy · d -0.00327");
	assert.equal(clusters.reduce((n, c) => n + c.rows.length, 0), 6, "every diverged row lands in exactly one cluster");
	assert.equal(entries.find(e => e.name === "drop/d").lane, "L1 bit-exact");
	assert.equal(entries.find(e => e.name === "measure-constraints/e").lane, "L3 constraints");
	assert.equal(entries.find(e => e.name === "events/f").lane, "L8 events");
	const previous = rows.map(r => (r.name === "drop/a" ? { ...r } : r.name === "gravity/g" ? { ...r } : r));
	const now = rows.map(r => (r.name === "drop/a" ? { ...r, status: "exact" } : r.name === "gravity/g" ? { ...r, status: "diverged", first: creep(2) } : r));
	const metrics = boardMetrics(now, previous);
	assert.equal(metrics.exactOrWithin, 2);
	assert.deepEqual(metrics.closed, { total: 1, byLane: [["L2 contacts", 1]], lost: ["gravity/g"], rows: [{ name: "drop/a", lane: "L2 contacts" }] });
	const fresh = boardMetrics(rows);
	assert.equal(fresh.near, 1);
	assert.equal(fresh.departAfter10, 1);
	assert.deepEqual(fresh.byGroup.find(g => g.group === "Friction"), { group: "Friction", rows: 2, exact: 0 });
	const md = clustersMarkdown({ file: "board/scoreboard.json", board: { solver: "nextgen" }, clusters, metrics: fresh, top: 2 });
	assert.match(md, /\| V1 \| 3 \| frame 1 · vy · d -0.00327 \|/);
	assert.match(md, /Top 2 of \d+ clusters/);
	assert.match(md, /\| V1 \| 3 \|.*\| - \|$/m, "no stages file: the Stage cell is a dash");
	const stages = {
		"drop/a": { stage: "row set" },
		"friction/b": { stage: "row set" },
		"fuzz/c": { stage: "position stage", moved: true },
	};
	assert.equal(stageCell(clusters[0], stages), "row set 2 (2 of 3 scenes traced; 1 trace moved the physics)");
	assert.equal(stageCell(clusters[0], { "fuzz/c": { stage: "x", moved: true } }), "none usable (0 of 3 scenes traced; 1 trace moved the physics)");
	assert.equal(stageCell(clusters[0], {}), "-");
	const staged = clustersMarkdown({ file: "board/scoreboard.json", board: { solver: "nextgen" }, clusters, metrics: fresh, top: 2, stages });
	assert.match(staged, /\| V1 \| 3 \|.*\| row set 2 \(2 of 3 scenes traced; 1 trace moved the physics\) \|$/m);
	assert.match(staged, /3 scenes recorded/);
});

test("solve-diff --record keeps each scene's first differing stage, newest run winning, and marks a take its trace moved", () => {
	const result = { first: { stage: "row set", what: "constraints", frame: 3, studio: 1, rEngine: 2 }, byStage: { "row set": 1 }, solves: [4, 4], matched: 4, differing: [{}] };
	const plain = stageEntry(result, { agreement: { compared: 2, residue: 0 }, at: "t" });
	assert.equal(plain.stage, "row set");
	assert.equal(plain.moved, false);
	assert.equal(stageEntry(result, { agreement: { firstDifference: { frame: 3 } } }).moved, true, "moved at the first difference's frame");
	assert.equal(stageEntry(result, { agreement: { firstDifference: { frame: 4 } } }).moved, false, "moved only after it: the first difference stands");
	assert.equal(stageEntry({ first: null, byStage: {}, solves: [2, 2], matched: 2, differing: [] }).stage, "none");
	const dir = fs.mkdtempSync(path.join(os.tmpdir(), "stages-"));
	const file = path.join(dir, "results", "stages.json");
	recordStage(file, "b/two", result, {});
	recordStage(file, "a/one", result, {});
	recordStage(file, "b/two", { ...result, first: { ...result.first, stage: "iteration 0" } }, {});
	const read = JSON.parse(fs.readFileSync(file, "utf8"));
	assert.deepEqual(Object.keys(read), ["a/one", "b/two"]);
	assert.equal(read["b/two"].stage, "iteration 0");
	assert.deepEqual(fs.readdirSync(path.dirname(file)), ["stages.json"], "no temp file left");
	fs.rmSync(dir, { recursive: true, force: true });
});

test("solve-diff aligns Studio's and r-engine's solver traces and names the first stage where a solve differs", () => {
	const flog = (solve, dt, its, end, extra = {}) => [
		`1 4 x,6,Info [FLog::PrimalConvergenceTrace] primal_trace ${JSON.stringify({ ev: "step", solve, island: 0, dt, bodies: 1, constraints: 4, rows: { linear: 12, angular: 0, unilateral: 4 }, ...extra })}`,
		`1 4 x,6,Info [FLog::PrimalConvergenceTrace] primal_trace ${JSON.stringify({ ev: "stage", solve, island: 0, stage: "velocity", budgets: { al: its.length, newton: 1, linear: 30 } })}`,
		...its.flatMap(([ib, ia, ab, aa], d) => [
			`1 4 x,6,Info [FLog::PrimalConvergenceTrace] primal_trace ${JSON.stringify({ ev: "newton", solve, island: 0, stage: "velocity", al: d, newton: 0, linear: { linear_solver: "Direct_BlockDiagonal", iterations: 0 } })}`,
			`1 4 x,6,Info [FLog::PrimalObjective] plain_al solve=${solve} island=0 stage=velocity dual=${d} newton=0 inertial_term_before=${ib} inertial_term_after=${ia} constraint_al_before=${ab} constraint_al_after=${aa}`,
		]),
		`1 4 x,6,Info [FLog::PrimalConvergenceTrace] primal_trace ${JSON.stringify({ ev: "step_end", solve, island: 0, max_speed: [end, 0], max_position_correction: [0, 0], max_displacement: [end * dt, 0] })}`,
	];
	const rEngine = (f, solve, dt, its, end, extra = {}) => JSON.stringify({ solver: "nextgen", f, phase: 0, solve, island: 0, dt, bodies: 1, constraints: 4,
		rows: { linear: 12, angular: 0, unilateral: 4 }, stages: { velocity: { budgets: { al: its.length || 2, newton: 1, linear: 30 },
			its: its.map(([ib, ia, ab, aa], d) => ({ al: d, newton: { linear_solver: "Direct_BlockDiagonal", iterations: 0 }, obj: { inertial_term_before: ib, inertial_term_after: ia, constraint_al_before: ab, constraint_al_after: aa } })) } },
		end: { maxSpeed: end, maxCorr: 0, maxDisp: end * dt }, ...extra });
	const its = [[1, 2, 3, 4], [2, 2.5, 4, 1]];
	const studio = ["PHX s take 0 attempt 1 PRE 1 0.5", ...flog(2, 1 / 240, its, 1), ...flog(3, 1 / 240, its, 1.5), "PHX s take 0 attempt 1 POST 1 0.5 0.008",
		"PHX s take 0 attempt 1 PRE 2 0.508", ...flog(4, 1 / 240, its, 2)].join("\n");
	const same = [rEngine(1, 0, 1 / 240, its, 1), rEngine(1, 1, 1 / 240, its, 1.5), rEngine(2, 2, 1 / 240, its, 2)].join("\n");
	const S = parseStudioTrace(studio);
	assert.deepEqual(S.map(s => [s.frame, s.solve, s.its.length, s.end.maxSpeed]), [[1, 2, 2, 1], [1, 3, 2, 1.5], [2, 4, 2, 2]]);
	const agree = solveDiff(S, parseREngineTrace(same));
	assert.equal(agree.first, null);
	assert.equal(agree.matched, 3);
	assert.match(diffText(agree), /No difference/);
	const stageOf = rEngineText => solveDiff(S, parseREngineTrace(rEngineText)).first;
	assert.equal(stageOf([rEngine(1, 0, 1 / 240, [[1.1, 2, 3, 4], its[1]], 1), rEngine(1, 1, 1 / 240, its, 1.5), rEngine(2, 2, 1 / 240, its, 2)].join("\n")).stage, "start state");
	assert.equal(stageOf([rEngine(1, 0, 1 / 240, [[1, 2, 3.5, 4], its[1]], 1), rEngine(1, 1, 1 / 240, its, 1.5), rEngine(2, 2, 1 / 240, its, 2)].join("\n")).stage, "constraint start");
	// The AL term after the Newton step, then the dual update as the next iteration's before; the last iteration counts too.
	const later = stageOf([rEngine(1, 0, 1 / 240, its, 1), rEngine(1, 1, 1 / 240, [[1, 2, 3, 4.01], its[1]], 1.5), rEngine(2, 2, 1 / 240, its, 2)].join("\n"));
	assert.deepEqual([later.stage, later.what, later.rEngineSolve], ["iteration 0", "AL term after the Newton step", "1:0"]);
	const update = stageOf([rEngine(1, 0, 1 / 240, its, 1), rEngine(1, 1, 1 / 240, [its[0], [2, 2.5, 4.01, 1]], 1.5), rEngine(2, 2, 1 / 240, its, 2)].join("\n"));
	assert.deepEqual([update.stage, update.what], ["iteration 0", "AL term after the dual update"]);
	assert.equal(stageOf([rEngine(1, 0, 1 / 240, its, 1), rEngine(1, 1, 1 / 240, [its[0], [2, 2.5, 4, 1.01]], 1.5), rEngine(2, 2, 1 / 240, its, 2)].join("\n")).stage, "iteration 1");
	assert.equal(stageOf([rEngine(1, 0, 1 / 240, its, 1), rEngine(1, 1, 1 / 120, its, 1.5), rEngine(2, 2, 1 / 240, its, 2)].join("\n")).stage, "rate");
	assert.equal(stageOf([rEngine(1, 0, 1 / 240, its, 1), rEngine(1, 1, 1 / 240, its, 1.5, { bodies: 2 }), rEngine(2, 2, 1 / 240, its, 2)].join("\n")).stage, "row set");
	const dropped = solveDiff(S, parseREngineTrace([rEngine(1, 0, 1 / 240, its, 1), rEngine(2, 2, 1 / 240, its, 2)].join("\n")));
	assert.deepEqual([dropped.first.stage, dropped.first.studioSolve, dropped.matched], ["missing in r-engine", "3:0", 2]);
	const extra = solveDiff(S, [...parseREngineTrace(same), { ...parseREngineTrace(same)[0], solve: 9, constraints: 0, prescribedRows: 2, bodies: 3 }]);
	assert.match(extra.differing.find(d => d.stage === "missing in Studio").what, /3 bodies, 0 constraints and 2 Prescribed rows Studio applies as forces/);
	const float32 = stageOf([rEngine(1, 0, 1 / 240, [], 1), rEngine(1, 1, 1 / 240, [], 1.25), rEngine(2, 2, 1 / 240, its, 2)].join("\n"));
	assert.deepEqual([float32.stage, float32.what, float32.float32], ["step end (float32 solve)", "maxDisp", true]);
	assert.ok(close(0.00416666688, 1 / 240) && !close(1, 1.00001));
});

test("land-check turns the review checklist into one verdict", () => {
	const row = (name, status, frame) => ({ name, context: "server", status, first: frame == null ? null : { frame } });
	const base = [row("a/one", "exact"), row("a/two", "diverged", 5), row("a/three", "diverged", 1), row("a/four", "diverged", 3)];
	assert.deepEqual(killSwitchDiff(base, base.map(r => ({ ...r }))), []);
	assert.deepEqual(killSwitchDiff(base, [base[0], { ...base[1], first: { frame: 6 } }, base[2], base[3]]), ["a/two"]);
	const candidate = [row("a/one", "exact"), row("a/two", "within-spread"), row("a/three", "diverged", 4), row("a/four", "diverged", 2)];
	assert.deepEqual(clusterMove(["a/two", "a/three", "a/four", "a/gone"], base, candidate),
		{ closed: ["a/two"], later: ["a/three"], same: [], earlier: ["a/four"], lost: ["a/gone"] });
	assert.deepEqual(clusterMove(["a/three"], base, [{ ...candidate[2], status: "error" }]).lost, ["a/three"], "an error on the candidate is lost, not unchanged");
	// A base exact row the candidate board does not have is lost too (regressions() only walks the candidate's rows).
	assert.deepEqual(missingGoodRows(base, candidate.slice(1)), [{ name: "a/one", kind: "lost match", base: "exact", candidate: "missing" }]);
	assert.deepEqual(killSwitchDiff(base, base.slice(1)), ["a/one"], "a row missing from the kill-switch-off board differs");
	// A base board scored on a CRLF checkout (fixture: the CRLF bytes' hash, fixtureLF: the LF hash) against a board from an
	// LF checkout (fixture: the LF hash) is the same board; a different expected file still differs.
	const crlf = base.map(r => ({ ...r, source: "s", fixture: "crlf", fixtureLF: "lf" }));
	const lf = base.map(r => ({ ...r, source: "s", fixture: "lf" }));
	assert.deepEqual(killSwitchDiff(crlf, lf), [], "line endings of the checkout are not a change");
	assert.deepEqual(killSwitchDiff(lf, crlf), []);
	assert.deepEqual(killSwitchDiff(crlf, [lf[0], { ...lf[1], fixture: "other" }, lf[2], lf[3]]), ["a/two"]);
	assert.deepEqual([fixtureKey(crlf[0]), fixtureKey(lf[0]), fixtureKey({}), indexEntry(crlf[0]).fixture], ["lf", "lf", null, "lf"]);
	const riser = { name: "a/four", kind: "peak position", base: 1, candidate: 3 };
	const riser2 = { ...riser, kind: "peak rotation" };
	assert.equal(verdictOf({ offDiffering: [], found: [] }).verdict, "PASS");
	assert.deepEqual(verdictOf({ offDiffering: null, found: [] }), { verdict: "REVIEW", reasons: ["kill switch not checked (give --off <board>)"] }, "no PASS without the kill switch");
	assert.equal(verdictOf({ offDiffering: ["a/two"], found: [] }).verdict, "FAIL");
	assert.equal(verdictOf({ offDiffering: [], found: [{ name: "a/one", kind: "lost match" }] }).verdict, "FAIL");
	assert.equal(verdictOf({ offDiffering: [], found: [riser], certificates: null }).verdict, "FAIL");
	assert.equal(verdictOf({ offDiffering: [], found: [riser], certificates: new Map([["a/four", { certified: false }]]) }).verdict, "FAIL");
	const certified = verdictOf({ offDiffering: [], found: [riser, riser2], certificates: new Map([["a/four", { certified: true }]]) });
	assert.deepEqual([certified.verdict, certified.reasons[0].startsWith("1 riser row")], ["REVIEW", true], "risers count by row");
	// distanceToStudio: the nearest take, the largest body distance in it; nothing comparable is Infinity, never certified.
	const item = rows => ({ kind: "f", rows: new Map(rows) });
	const at = p => [...p, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0];
	const arm = { items: new Map([["A", item([[3, at([0, 1, 0])]])], ["B", item([[3, at([0, 0, 0])]])]]) };
	const takes = [{ items: new Map([["A", item([[3, at([0, 0, 0])]])], ["B", item([[3, at([0, 0, 0])]])]]) }, { items: new Map([["A", item([[3, at([0, 0.5, 0])]])], ["B", item([[3, at([0, 0, 0.25])]])]]) }];
	assert.equal(distanceToStudio(arm, takes, 3), 0.5);
	assert.equal(distanceToStudio(arm, takes, 4), Infinity);
	const text = landCheckText({ verdict: "REVIEW", reasons: ["1 riser"], off: [], found: [riser, riser2], notComparable: 0, good: [1, 2],
		cluster: { ids: ["V3"], rows: 4, moved: clusterMove(["a/two"], base, candidate) },
		certificates: [{ name: "a/four", parted: true, side: "server", worldPhase: 1, frame: 9, body: "Box", field: "px", baseFirst: 4, baseDistance: 0.2, candidateDistance: 0.3, ratio: 1.5, certified: true }] });
	assert.match(text, /^LAND-CHECK: REVIEW/);
	assert.match(text, /identical to the base board/);
	assert.match(text, /regressions: 2 in 1 row\(s\)/);
	assert.match(text, /closed 1, departing later 0/);
	assert.match(text, /a\/four: certified: arms part at frame 9 \(server, world phase 1, Box px\); the base left Studio at frame 4; distance to Studio at the parting: base 0.2, candidate 0.3, ratio 1.5/);
});

test("solve-diff pairs a solve one side lacks as a gap, and its CLI reads frame windows strictly", () => {
	const solve = (solve, constraints, frame = 1, bodies = 2) => ({ frame, solve, island: 0, dt: 1 / 240, bodies, constraints, rows: { linear: 3 * constraints, angular: 0, unilateral: constraints }, its: [], end: null });
	// Studio has an extra solve in the middle: the others pair with their own kind, the extra one is the gap.
	const studio = [solve(1, 18), solve(2, 17), solve(3, 16), solve(4, 15), solve(5, 14)];
	const rEngine = [solve(0, 18), solve(1, 16), solve(2, 15), solve(3, 14)];
	const result = solveDiff(studio, rEngine);
	assert.deepEqual([result.matched, result.first.stage, result.first.studioSolve], [4, "missing in r-engine", "2:0"]);
	// Strangers at the end: the gap goes last, so the first difference is the first real one.
	const tail = solveDiff([solve(1, 18), solve(2, 9)], [solve(0, 18)]);
	assert.deepEqual([tail.matched, tail.first.stage, tail.first.studioSolve], [1, "missing in r-engine", "2:0"]);
	// Frames anchor the alignment when the traces share them.
	const anchored = solveDiff([solve(1, 18, 1), solve(2, 18, 2)], [solve(0, 18, 2), solve(1, 18, 3)]);
	assert.equal(anchored.anchored, true);
	assert.deepEqual(anchored.differing.map(d => d.stage), ["missing in r-engine", "missing in Studio"]);
	assert.match(diffText(anchored, { all: true }), /Studio frame 1 \(Studio solve 1:0, r-engine solve -\): missing in r-engine/);
	// A solve on one side only is named by its cause: r-engine wakes the island a frame late, Studio puts it to sleep first.
	assert.deepEqual(anchored.differing.map(d => d.cause), ["wake", "sleep"]);
	assert.match(anchored.differing[0].what, /wake: r-engine first solves an island of 2 bodies at frame 2$/);
	assert.match(anchored.differing[1].what, /sleep: Studio last solves an island of 2 bodies at frame 2$/);
	const gap = solveDiff([1, 2, 3, 4].map(f => solve(f, 6, f)), [solve(1, 6, 1), solve(2, 6, 4)]);
	assert.deepEqual(gap.differing.map(d => [d.studioFrame, d.cause]), [[2, "sleep"], [3, "sleep"]]);
	assert.match(gap.first.what, /r-engine solves no island of 2 bodies from frame 2 to 3$/);
	// r-engine splits Studio's 3-body island into 2 + 1; r-engine steps an island once where Studio steps it twice.
	const split = solveDiff([solve(1, 6, 1, 3), solve(2, 6, 2, 3)], [solve(1, 6, 1, 3), solve(2, 3, 2, 2), solve(3, 1, 2, 1)]);
	assert.deepEqual(split.differing.map(d => [d.stage, d.cause ?? null]), [["row set", null], ["missing in Studio", "island split"]]);
	assert.match(split.differing[1].what, /island split: Studio solves those 3 bodies as 3 that frame, not 2 \+ 1$/);
	// Not a split when the two sides' islands that frame hold different bodies (2 + 4 against 5).
	const unrelated = solveDiff([{ ...solve(1, 6, 1), bodies: 2 }, { ...solve(1, 6, 1, 4), island: 1 }], [solve(1, 6, 1, 5)]);
	assert.deepEqual(unrelated.differing.filter(d => d.stage === "missing in r-engine").map(d => d.cause ?? null), [null]);
	const substeps = solveDiff([solve(1, 6, 1), solve(2, 6, 1), solve(3, 6, 2)], [solve(1, 6, 1), solve(2, 6, 2)]);
	assert.deepEqual(substeps.differing.map(d => d.cause), ["substeps"]);
	assert.match(substeps.first.what, /substeps: r-engine solves an island of 2 bodies in 1 steps that frame, not 2$/);
	// Two islands of as many bodies in one step, one of them missing: a sleeping island, not a substep.
	const twin = f => [solve(f, 6, f), { ...solve(f, 6, f), island: 1 }];
	const asleep = solveDiff([1, 2, 3].flatMap(twin), [...twin(1), ...twin(2), solve(3, 6, 3)]);
	assert.deepEqual(asleep.differing.map(d => [d.studioFrame, d.cause]), [[3, "sleep"]]);
	// Both sides sleep from frame 4; Studio wakes at 7, r-engine only at 9: frames 7 and 8 are a late wake, not a sleep.
	const frames = list => list.map(f => solve(f, 6, f));
	const late = solveDiff(frames([1, 2, 3, 7, 8, 9]), frames([1, 2, 3, 9]));
	assert.deepEqual(late.differing.map(d => [d.studioFrame, d.cause]), [[7, "wake"], [8, "wake"]]);
	assert.match(late.first.what, /wake: r-engine wakes an island of 2 bodies only at frame 9$/);
	// The cause reads the whole traces, so --frames does not change it.
	const gapped = [frames([...Array(20).keys()].map(i => i + 1)), frames([1, 2, 3, 4, 5, 6, 7, 8, 9, 15, 16, 17, 18, 19, 20])];
	const whole = solveDiff(...gapped).differing, windowed = solveDiff(...gapped, { from: 10, to: 12 }).differing;
	assert.deepEqual(windowed.map(d => d.what), whole.filter(d => d.studioFrame >= 10 && d.studioFrame <= 12).map(d => d.what));
	assert.match(windowed[0].what, /sleep: r-engine solves no island of 2 bodies from frame 10 to 14$/);
	// Without shared frames the cause is left out: frames on the two sides mean different moments.
	const unanchored = solveDiff([solve(1, 18, 1), solve(2, 9, 2)], [solve(0, 18, 5)]);
	assert.deepEqual([unanchored.anchored, unanchored.first.stage, unanchored.first.cause], [false, "missing in r-engine", undefined]);
	assert.deepEqual([parseArgs(["a", "--frames", "10-"]).from, parseArgs(["a", "--frames", "10-"]).to], [10, Infinity]);
	assert.deepEqual([parseArgs(["a", "--frames", "7"]).from, parseArgs(["a", "--frames", "7"]).to], [7, 7]);
	assert.deepEqual([parseArgs(["a", "--frames", "-4"]).from, parseArgs(["a", "--frames", "-4"]).to], [-Infinity, 4]);
	assert.throws(() => parseArgs(["a", "--tol", "abc"]), /--tol/);
	assert.throws(() => parseArgs(["a", "--frames", "x"]), /--frames/);
	assert.throws(() => parseArgs(["a", "--r-engine"]), /needs a value/);
	// The replay of a traced take runs on the take's own cadence, at its world phase, with the witness.
	const replay = takeReplay({ name: "g/s", context: "server", frames: 3 }, { clock: "normal", cadence: { server: { dt: [0.0083333, 0.0666667, 0.0166667] } },
		birth: { server: { setupPosts: 0, born: { p: [0, 32, 0] } } }, traceBirth: { worldPhase: 1 } });
	assert.deepEqual([replay.spec.replayDt.length, replay.spec.replayFrameClock, replay.spec.witnessHeight, replay.worldPhase, replay.observeSteps], [3, false, 32, 1, true]);
	assert.throws(() => takeReplay({ context: "server" }, { cadence: { server: { dt: [0.01] } }, birth: { server: { setupPosts: 2 } } }), /setup frame/);
});

test("solve-diff pairs a frame's islands by mass before shape, and leaves r-engine's Prescribed rows out of its counts", () => {
	const isl = (solve, mass, constraints, bodies = 2) => ({ frame: 1, solve, island: 0, dt: 1 / 240, bodies, constraints, mass: { total: mass, min: mass / bodies, max: mass / bodies },
		rows: { linear: 3 * constraints, angular: 0, unilateral: 0 }, its: [], end: null });
	// Studio solves the heavy island first, r-engine last; by order the shapes would pair the wrong islands.
	const studio = [isl(10, 22.881, 5, 3), isl(11, 1.4, 1), isl(12, 2.8, 2)];
	const rEngine = [isl(0, 1.4, 1), isl(1, 2.8, 2), isl(2, 22.881000001, 6, 3)];
	const pairs = pairFrame(studio, rEngine);
	assert.deepEqual(pairs.map(([s, r]) => [s.solve, r.solve]), [[10, 2], [11, 0], [12, 1]], "in Studio's order, each with its own mass");
	const result = solveDiff(studio, rEngine);
	assert.deepEqual([result.first.studioSolve, result.first.what, result.first.studio, result.first.rEngine], ["10:0", "constraints", 5, 6]);
	// Substeps of one island pair in order; a mass only one side has goes through the shape alignment.
	const sub = pairFrame([isl(1, 4, 1), isl(2, 4, 2)], [isl(0, 4, 1), isl(1, 4, 2), isl(2, 9, 1)]);
	assert.deepEqual(sub.map(([s, r]) => [s?.solve ?? null, r?.solve ?? null]), [[1, 0], [2, 1], [null, 2]]);
	// Islands of one mass in one step pair by their logged terms, step by step (plane-offset-clock's arms).
	const arm = (solve, island, term) => ({ ...isl(solve, 2, 1), island, position: { inertialAfter: term } });
	const arms = pairFrame([arm(5, 0, 14285), arm(5, 1, 57142), arm(7, 0, 0.2267), arm(7, 1, 0.907)],
		[arm(0, 0, 57142), arm(0, 1, 14285.1), arm(1, 0, 0.9071), arm(1, 1, 0.2268)]);
	assert.deepEqual(arms.map(([s, r]) => `${s.solve}:${s.island}-${r.solve}:${r.island}`), ["5:0-0:1", "5:1-0:0", "7:0-1:1", "7:1-1:0"]);
	// ... after the rows: an equal-mass island with the same rows comes before closer terms (pivot-startup-threshold's joints).
	const joint = (solve, island, constraints, term) => ({ ...arm(solve, island, term), constraints });
	const joints = pairFrame([joint(5, 0, 1, 3), joint(5, 1, 2, 4)], [joint(0, 0, 2, 3), joint(0, 1, 1, 4)]);
	assert.deepEqual(joints.map(([s, r]) => `${s.island}-${r.island}`), ["0-1", "1-0"]);
	// A solve only r-engine has, first in r-engine's order, is the first difference (rocket-propulsion-77's extra island).
	const extra = pairFrame([isl(5, 2, 1), isl(6, 3, 1)], [isl(0, 9, 0, 3), isl(1, 2, 1), isl(2, 9, 0, 3), isl(3, 3, 1)]);
	assert.deepEqual(extra.map(([s, r]) => [s?.solve ?? null, r?.solve ?? null]), [[null, 0], [5, 1], [null, 2], [6, 3]]);
	// Without masses (older traces) the frame aligns by shape as before.
	const bare = s => ({ ...s, mass: undefined });
	assert.deepEqual(pairFrame([bare(isl(1, 1, 1))], [bare(isl(0, 1, 1))]).map(([s, r]) => [s.solve, r.solve]), [[1, 0]]);
	// Row counts: a contact (Normal + two tangents) is one constraint; a hinge's blocks and a spring's Force row one each; Torque's
	// Prescribed row is not counted, as Studio counts none.
	const row = (kind, owner, block, joint, angular = false) => ({ kind, owner, block, joint, angular });
	const rowList = [row("Normal", null, 0, false), row("Tangent", null, 0, false), row("TangentSecond", null, 0, false),
		row("Bounded", "4:0", 0, true), row("Bounded", "4:0", 0, true), row("Bounded", "4:0", 1, true, true),
		row("Prescribed", "7:0", 0, true, true), row("Force", "8:0", 0, true)];
	assert.deepEqual(rEngineCounts(rowList), { constraints: 4, rows: { linear: 6, angular: 1, unilateral: 1 }, prescribedRows: 1 });
	// A joint's one-sided row is unilateral only with a finite bound: a winch's row counts (loaded-winch: 3 for 3 winches),
	// a taut rope's does not (cradle-tangent-start).
	const oneSided = (owner, hi) => ({ ...row("Normal", owner, 0, true), hi });
	assert.deepEqual(rEngineCounts([oneSided("5:0", 416.7), oneSided("6:0", null)]).rows, { linear: 2, angular: 0, unilateral: 1 });
	const step = (extra) => JSON.stringify({ solver: "nextgen", f: 1, phase: 0, solve: 0, island: 0, dt: 1 / 240, bodies: 2, constraints: 5,
		rows: { linear: 6, angular: 2, unilateral: 1 }, mass: { total: 1, min: 0.5, max: 0.5 }, stages: {}, ...extra });
	const [listed] = parseREngineTrace(step({ rowList }));
	assert.deepEqual([listed.constraints, listed.rows, listed.prescribedRows], [4, { linear: 6, angular: 1, unilateral: 1 }, 1]);
	assert.equal(parseREngineTrace(step({ rowList: [oneSided("5:0", 416.7), oneSided("6:0", null), row("Normal", "7:0", 0, false)] }))[0].limitRows, 2,
		"--skip-limit-al counts a joint's one-sided rows, not a contact's");
	const rocket = { ...isl(0, 1, 1), its: [{ inertialBefore: 1e-9 }], prescribedRows: 2 };
	assert.match(solveDiff([{ ...isl(1, 1, 1), its: [{ inertialBefore: 27.2 }] }], [rocket]).first.what, /r-engine solves 2 Prescribed rows Studio applies as forces/);
	const [unlisted] = parseREngineTrace(step({}));
	assert.deepEqual([unlisted.constraints, unlisted.prescribedRows], [5, null], "a step without its rows keeps r-engine's counts");
	assert.equal(unlisted.limitRows, null, "a step without its rows never skips its AL terms");
});

test("solve-diff reads PRE lines naming the take's clock, compares the AL term after the Newton step and the dual update, and skips float32's logged speed", () => {
	const flog = [
		"1 4 x,6,Info [FLog::CreatorOutput] PHX g/s take 0 attempt 1 clock 12bf6c35-698b-433c-8a01-137e2e468ea3 PRE 7 6.03",
		`1 4 x,6,Info [FLog::PrimalConvergenceTrace] primal_trace ${JSON.stringify({ ev: "step", solve: 3, island: 0, dt: 1 / 240, bodies: 1, constraints: 1, rows: { linear: 3, angular: 0, unilateral: 0 } })}`,
	].join("\n");
	assert.deepEqual(parseStudioTrace(flog).map(s => [s.frame, s.solve]), [[7, 3]]);
	const it = (alBefore, alAfter) => ({ inertialBefore: 1, inertialAfter: 1, alBefore, alAfter });
	const solve = (its, end = null) => ({ frame: 1, solve: 0, island: 0, dt: 1 / 240, bodies: 1, constraints: 1, rows: { linear: 3, angular: 0, unilateral: 0 }, its, end });
	// Both log a dual iteration's after term before its update (0.047); the update shows in the next before (0.1415).
	const studioAl = solve([it(0, 0.047), it(0.1415, 0.0004)]);
	assert.equal(compareSolve(studioAl, solve([it(0, 0.047), it(0.1415, 0.0004)])), null);
	assert.deepEqual(Object.values(compareSolve(studioAl, solve([it(0, 0.1415), it(0.1415, 0.0004)]))), ["iteration 0", "AL term after the Newton step", 0.047, 0.1415]);
	assert.deepEqual(Object.values(compareSolve(studioAl, solve([it(0, 0.047), it(0.2, 0.0004)]))), ["iteration 0", "AL term after the dual update", 0.1415, 0.2]);
	assert.deepEqual(Object.values(compareSolve(studioAl, solve([it(0, 0.047), it(0.1415, 0.0009)]))), ["iteration 1", "AL term after the Newton step", 0.0004, 0.0009], "the last iteration counts too");
	// --skip-limit-al: Studio logs an engaged limit's AL term at a factor of its own; a solve with a unilateral joint row
	// compares its inertial terms only (nextgen-triage/limit-rest-one-load f1: Studio 0.00365, r-engine 0.00743).
	const limited = { ...solve([it(0, 0.0074), it(0.0223, 0.0001)]), limitRows: 1 };
	const studioLimit = solve([it(0, 0.0036), it(0.0141, 0)]);
	assert.deepEqual(Object.values(compareSolve(studioLimit, limited)), ["iteration 0", "AL term after the Newton step", 0.0036, 0.0074]);
	assert.equal(compareSolve(studioLimit, limited, 1e-6, { skipLimitAl: true }), null);
	assert.equal(compareSolve({ ...studioLimit, its: [it(0.5, 0.0036)] }, { ...limited, its: [it(0.9, 0.0074)] }, 1e-6, { skipLimitAl: true }), null, "the AL term before iteration 0 too");
	assert.equal(parseArgs(["a", "b", "--skip-limit-al"]).skipLimitAl, true);
	assert.equal(solveDiff([studioLimit], [limited], { skipLimitAl: true }).first, null);
	assert.notEqual(solveDiff([studioLimit], [limited]).first, null);
	assert.deepEqual(Object.values(compareSolve(studioLimit, { ...limited, its: [{ ...it(0, 0.0074), inertialAfter: 2 }] }, 1e-6, { skipLimitAl: true })).slice(0, 2), ["iteration 0", "inertial term after"]);
	assert.deepEqual(Object.values(compareSolve(studioAl, solve([it(0, 0.1415), it(0.1415, 0.0004)]), 1e-6, { skipLimitAl: true })).slice(0, 2), ["iteration 0", "AL term after the Newton step"], "no limit row: AL still counts");
	// r-engine's float32 path logs no iterations and a wrong speed: only the correction and displacement count.
	const end = (maxSpeed, maxCorr) => ({ maxSpeed, maxCorr, maxDisp: 0.1 });
	assert.equal(compareSolve(solve([it(0, 0)], end(2, 0.01)), solve([], end(15, 0.01))), null);
	assert.equal(compareSolve(solve([it(0, 0)], end(2, 0.01)), solve([], end(15, 0.02))).what, "maxCorr");
});

test("probe scenes keep a traced take's trace only when it matches a published take, and an empty trace is a note", async () => {
	assert.ok(solverTraceScene({ name: "measure-contact/a", context: "server" }));
	assert.ok(solverTraceScene({ name: "fuzz-reduce-c1/r1", context: "server" }));
	assert.ok(solverTraceScene({ name: "solver-probes/x", context: "server" }));
	assert.ok(!solverTraceScene({ name: "measure-humanoid/client/a", context: "client" }), "server scenes only");
	assert.ok(!solverTraceScene({ name: "friction/a", context: "server" }));
	const root = fs.mkdtempSync(path.join(os.tmpdir(), "solver-traces-"));
	try {
		const scratch = path.join(root, "scratch"), cache = path.join(root, "cache");
		const items = [{ name: "measure-contact/a", context: "server" }, { name: "measure-contact/b", context: "server" }, { name: "friction/c", context: "server" }];
		const tag = (s, n) => `${s} take ${n} attempt 1`;
		const line = text => `1 4 x,6,Info [FLog::${text}`;
		const raw = (s, n, clockId = "c1") => ({ clockId, hash: "h1", traceTag: tag(s, n), birth: { server: null } });
		for (const [s, n] of [["measure-contact/a", 0], ["measure-contact/a", 1], ["measure-contact/b", 0], ["friction/c", 0], ["measure-contact/e", 0]]) {
			fs.mkdirSync(path.join(scratch, s), { recursive: true });
			fs.writeFileSync(path.join(scratch, s, n + ".json"), JSON.stringify(raw(s, n)));
		}
		items.push({ name: "measure-contact/e", context: "server" });
		fs.writeFileSync(path.join(scratch, "solver-trace.log"), [
			line(`CreatorOutput] PHX ${tag("measure-contact/a", 0)} BEGIN`), line('PrimalConvergenceTrace] primal_trace {"ev":"step","solve":1}'), line(`CreatorOutput] PHX ${tag("measure-contact/a", 0)} END`),
			line(`CreatorOutput] PHX ${tag("measure-contact/a", 1)} ARMED True True`), line(`CreatorOutput] PHX ${tag("measure-contact/a", 1)} BEGIN`), line(`CreatorOutput] PHX ${tag("measure-contact/a", 1)} END`),
			line(`CreatorOutput] PHX ${tag("measure-contact/e", 0)} BEGIN`), line('PrimalConvergenceTrace] primal_trace {"ev":"step","solve":1}'), line(`CreatorOutput] PHX ${tag("measure-contact/e", 0)} END`),
		].join("\r\n"));
		// The trace moved measure-contact/e's take: it leaves every published take, so its trace is never kept.
		const agree = s => s.name === "measure-contact/e" ? { compared: 2, residue: 0, firstDifference: { take: 1, frame: 1, label: "free-2.a", field: "px" } } : { compared: 2, residue: 0, matches: 1 };
		const notes = keepSolverTraces(items, scratch, 2, cache, agree);
		assert.match(notes[0], /^Solver traces: 1 take\(s\) kept in .*; 1 not kept: not bit-identical to a published take\.$/);
		assert.ok(notes.some(n => /measure-contact\/e take 0 attempt 1: trace not kept: WARNING: leaves every untraced take/.test(n)), "a moved take keeps no trace");
		assert.ok(!fs.existsSync(path.join(cache, "solver-trace", studio, "measure-contact/e")));
		assert.ok(!fs.existsSync(path.join(scratch, "trace-sections")), "the split sections are removed");
		assert.ok(notes.some(n => /measure-contact\/a take 1 attempt 1: Studio solved no island/.test(n)), "an empty trace is a note");
		assert.ok(notes.some(n => /measure-contact\/b take 0 attempt 1: no solver-trace markers/.test(n)));
		assert.ok(!notes.some(n => /friction\/c/.test(n)), "only probe scenes keep traces");
		const folder = path.join(cache, "solver-trace", studio, "measure-contact/a");
		assert.deepEqual(fs.readdirSync(folder).sort(), ["c1-0.flog.zst", "c1-0.json.zst"]);
		const found = await studioTake("measure-contact/a", path.join(cache, "solver-trace", studio), 0);
		assert.match(found.flog, /"ev":"step","solve":1/);
		assert.ok(!found.flog.includes("\r"), "lines are written without the log's CR");
		assert.equal(found.take.traceTag, tag("measure-contact/a", 0));
		assert.equal(found.take.traceAgreement.matches, 1);
		await assert.rejects(studioTake("measure-contact/a", path.join(cache, "solver-trace", studio), 3), /no take 3/);
		// The newest take first, and only takes of the scene as it is now.
		const { zstdCompressSync } = await import("node:zlib");
		fs.writeFileSync(path.join(folder, "c2-0.flog.zst"), zstdCompressSync(Buffer.from("newer\n")));
		fs.writeFileSync(path.join(folder, "c2-0.json.zst"), zstdCompressSync(Buffer.from(JSON.stringify({ hash: "h1", clockId: "c2" }))));
		const later = new Date(Date.now() + 60_000);
		fs.utimesSync(path.join(folder, "c2-0.flog.zst"), later, later);
		assert.equal((await studioTake("measure-contact/a", path.join(cache, "solver-trace", studio), 0, "h1")).flog, "newer\n");
		assert.equal((await studioTake("measure-contact/a", path.join(cache, "solver-trace", studio), "c1-0", "h1")).take.clockId, "c1");
		await assert.rejects(studioTake("measure-contact/a", path.join(cache, "solver-trace", studio), 0, "h2"), /older version of the scene/);
		assert.deepEqual(keepSolverTraces(items, scratch, 2, null, agree), ["Solver traces not kept: set R_ENGINE_PHYSICS_TRUTH_CACHE to keep them."]);
	} finally {
		fs.rmSync(root, { recursive: true, force: true });
	}
});

test("a solver-trace log is split by take as it streams, never read whole", () => {
	const root = fs.mkdtempSync(path.join(os.tmpdir(), "trace-split-"));
	try {
		const log = path.join(root, "solver-trace.log"), tags = ["s/a take 0 attempt 1 clock c", "s/a take 1 attempt 1 clock c", "s/b take 0 attempt 1 clock c"];
		// ~20 MB: sections cross the reader's 8 MB chunks, with CRLF line ends and a multi-byte character on a boundary.
		const filler = "1 4 x,6,Info [FLog::PrimalConvergenceTrace] primal_trace {\"ev\":\"iter\",\"note\":\"é\"}";
		const fd = fs.openSync(log, "w");
		const write = text => fs.writeSync(fd, text + "\r\n");
		write("noise before");
		write(`PHX ${tags[0]} ARMED True True`);
		write(`PHX ${tags[0]} BEGIN`);
		for (let i = 0; i < 150_000; i++) write(filler);
		write(`PHX ${tags[0]} END`);
		write(`PHX ${tags[1]} BEGIN`);
		write("no solver line here");
		write(`PHX ${tags[1]} END`);
		write(`PHX ${tags[2]} BEGIN`);
		for (let i = 0; i < 100_000; i++) write(filler);
		fs.closeSync(fd);
		const sections = splitTraceLog(log, tags, path.join(root, "sections"));
		const a = sections.get(tags[0]), b = sections.get(tags[1]), c = sections.get(tags[2]);
		assert.equal(a.lines, 150_002);
		assert.ok(a.complete && a.solved);
		assert.match(a.armed, /ARMED True True/);
		const text = fs.readFileSync(a.file, "utf8").split("\n");
		assert.equal(text[0], `PHX ${tags[0]} BEGIN`);
		assert.equal(text[150_001], `PHX ${tags[0]} END`);
		assert.ok(text.slice(1, 150_001).every(l => l === filler), "every line whole, no CR");
		assert.ok(b.complete && !b.solved && b.lines === 3);
		assert.ok(!c.complete, "a take whose END never came is incomplete");
	} finally {
		fs.rmSync(root, { recursive: true, force: true });
	}
});

test("the row store in memory writes the board JSON.stringify gives, and a row added from its stored parts writes the same bytes", () => {
	const dir = fs.mkdtempSync(path.join(os.tmpdir(), "row-memory-"));
	try {
		const described = [];
		const store = rowMemory(row => { described.push(row.name); return { md: "| " + row.name + " |" }; });
		const full = [
			{ name: "b", status: "diverged", perf: undefined, max: { position: 2, rotation: -0 }, clocks: [{ take: 1 }], sides: { server: { alignment: { method: "time" }, note: "é " } } },
			{ name: "a", status: "error", error: "missing truth", perf: undefined, missing: ["warn: x missing: y"] },
			{ name: "c", status: "exact", sides: { client: { max: -0 } }, clocks: null, value: NaN },
		];
		const added = full.map(row => store.add(row));
		assert.deepEqual(described, ["b", "a", "c"]);
		// (the in-memory row is what JSON gives back)
		assert.ok(Object.is(added[0].max.rotation, 0));
		assert.equal(added[2].value, null);
		assert.equal(added[0].sides.server.alignment.method, "time");
		assert.ok(!("perf" in added[1]));
		assert.equal(added[1][rowMeta].md, "| a |");
		// A second store takes row b back from its parts without describing it again.
		const again = rowMemory(() => { throw new Error("described again"); });
		const parts = store.stored(added[0]);
		const back = again.addStored(parts.frame, parts.meta, parts.fields);
		assert.deepEqual(back.sides, added[0].sides);
		assert.deepEqual(Object.keys(back), Object.keys(added[0]));
		const report = { scoreVersion: 4, solver: "nextgen", totals: { exact: 1 }, rows: [added[1], added[0], added[2]] };
		const written = store.write(path.join(dir, "one", "scoreboard.json"), report);
		const text = fs.readFileSync(path.join(dir, "one", "scoreboard.json"));
		assert.equal(text.toString("utf8"), JSON.stringify({ ...report, rows: [full[1], full[0], full[2]] }) + "\n");
		assert.equal(written.size, text.length);
		assert.equal(written.sha256, sha256Hex(text));
		for (const [i, row] of [full[1], full[0], full[2]].entries()) assert.equal(text.toString("utf8", written.spans[i][0], written.spans[i][0] + written.spans[i][1]), JSON.stringify(row));
		const twice = again.write(path.join(dir, "two", "scoreboard.json"), { rows: [back] });
		assert.equal(fs.readFileSync(path.join(dir, "two", "scoreboard.json"), "utf8"), JSON.stringify({ rows: [full[0]] }) + "\n");
		assert.equal(twice.spans.length, 1);
		assert.throws(() => store.write(path.join(dir, "x.json"), { rows: [{ name: "x" }] }), /must come from this row store/);
	} finally { fs.rmSync(dir, { recursive: true, force: true }); }
});

const sha256Hex = buffer => createHash("sha256").update(buffer).digest("hex");

test("a board's index matches its rows, regressions read from it as from the board, and an edited board's index is not used", () => {
	const dir = fs.mkdtempSync(path.join(os.tmpdir(), "board-index-"));
	try {
		const group = (worldPhase, method, first, position) => ({ worldPhase, ticks: 4, scheduleKey: "k" + worldPhase, result: { alignment: { method, coverage: "full", commonSeconds: 2, lastGridFrame: 120 }, first: { frame: first }, max: { position, rotation: 1 } } });
		const row = (name, first, position, extra = {}) => ({ name, context: "server", tags: [], status: "diverged", first: { frame: first }, max: { position, rotation: 1 }, source: "s-" + name, fixture: "f",
			reference: { sha256: "r-" + name, coverage: "full" }, sides: { server: { birthPhase: { groups: [group(0, "time", first, position), group(1, "steps", first + 5, position)] } } }, ...extra });
		const boards = {};
		for (const [label, rows] of [["base", [row("a/x", 50, 0.1), row("a/y", 40, 1), row("a/z", 30, 2, { remoteBand: { status: "pass" } })]],
			["candidate", [row("a/x", 20, 0.1), row("a/y", 40, 3), row("a/z", 30, 2, { remoteBand: { status: "fail" } })]]]) {
			const store = rowMemory(r => ({ index: indexEntry(r) }));
			const added = rows.map(r => store.add(r));
			const report = { scoreVersion: 4, solver: "nextgen", studio: "pin", build: "b", flagFile: null, totals: { diverged: 3 }, rows: added };
			const file = path.join(dir, label, "scoreboard.json");
			const written = store.write(file, report);
			writeIndex(file, report, written, added.map(r => ({ entry: r[rowMeta].index, sha256: r[rowMeta].sha256 })));
			boards[label] = { file, rows };
		}
		const index = readIndex(path.join(dir, "candidate"));
		assert.ok(index);
		assert.equal(index.version, 1);
		const text = fs.readFileSync(boards.candidate.file);
		for (const entry of index.rows) assert.equal(sha256Hex(text.subarray(entry.offset, entry.offset + entry.length)), entry.rowSha256);
		const fromBoards = regressions(boards.candidate.rows, boards.base.rows);
		const fromIndex = regressions(comparableRows(index), comparableRows(readIndex(boards.base.file)));
		assert.deepEqual(fromIndex, fromBoards);
		assert.deepEqual(fromIndex.notComparable, fromBoards.notComparable);
		assert.ok(fromBoards.length >= 2);
		// The command prints the same either way.
		const cli = extra => spawnSync(process.execPath, [path.join(here, "regressions.mjs"), path.join(dir, "base"), path.join(dir, "candidate")], { encoding: "utf8", env: { ...process.env, ...extra } });
		const viaIndex = cli({}), viaBoards = cli({ AV_REGRESSIONS_INDEX: "0" });
		assert.equal(viaIndex.stdout, viaBoards.stdout);
		assert.equal(viaIndex.status, viaBoards.status);
		// An edit to the board (another size or modification time) leaves its index unused.
		fs.appendFileSync(boards.candidate.file, " ");
		assert.equal(readIndex(path.join(dir, "candidate")), null);
		assert.equal(readIndex(path.join(dir, "base"), { AV_REGRESSIONS_INDEX: "0" }), null);
		fs.writeFileSync(indexPath(boards.base.file), "{\"version\":2}");
		assert.equal(readIndex(path.join(dir, "base")), null);
	} finally { fs.rmSync(dir, { recursive: true, force: true }); }
});

test("the board store keeps rows byte for byte, drops the least recently used past its cap, and a damaged store is never trusted", () => {
	const dir = fs.mkdtempSync(path.join(os.tmpdir(), "score-pack-"));
	try {
		const pack = openPack(path.join(dir, "a"), 40_000);
		const store = rowMemory(r => ({ md: r.name }));
		const row = store.add({ name: "x/one", status: "exact", sides: { server: { v: 1.5 } } });
		putRow(pack, "k1", store.stored(row), "status");
		pack.flush();
		const hit = getRow(pack, "k1");
		assert.equal(hit.perfAfter, "status");
		assert.ok(hit.frame.equals(store.stored(row).frame));
		assert.equal(getRow(pack, "missing"), null);
		// Incompressible values past the cap: the oldest go first, the newest stay.
		for (let i = 0; i < 12; i++) { pack.put("t", "big" + i, randomBytes(8000)); pack.flush(); }
		const { bytes } = pack.stats();
		assert.ok(bytes <= 40_000, "store over its cap: " + bytes);
		assert.equal(pack.get("big0"), null);
		assert.ok(pack.get("big11"));
		pack.close();
		// A store in write-ahead-log mode that another board holds open stays in that mode and works (switching it
		// failed with "database is locked" and turned both boards' stores off).
		const other = new DatabaseSync(path.join(dir, "a", "pack.sqlite"));
		other.exec("PRAGMA journal_mode = WAL");
		other.prepare("SELECT COUNT(*) AS n FROM entries").get();
		const second = openPack(path.join(dir, "a"), 40_000);
		assert.ok(second.get("big11"));
		second.put("t", "after", Buffer.from("x"));
		second.flush();
		assert.equal(String(second.get("after")), "x");
		second.close();
		other.close();
		// A file that is not a database turns the store off for the run (run.mjs then scores without it).
		fs.mkdirSync(path.join(dir, "b"));
		fs.writeFileSync(path.join(dir, "b", "pack.sqlite"), Buffer.alloc(4096, 7));
		const href = JSON.stringify(pathToFileURL(path.join(here, "score-pack.mjs")).href);
		const child = spawnSync(process.execPath, ["-e", `import(${href}).then(m => console.log(m.scorePack() === null ? "off" : "on"))`],
			{ encoding: "utf8", env: { ...process.env, AV_SCORE_PACK_DIR: path.join(dir, "b"), AV_BOARD_FAST: "1", AV_SCORE_PACK: "1" } });
		assert.equal(child.stdout.trim(), "off", child.stderr);
		assert.match(child.stderr, /Board store off for this run/);
		for (const env of [{ AV_SCORE_PACK: "0" }, { AV_BOARD_FAST: "0" }]) {
			const off = spawnSync(process.execPath, ["-e", `import(${href}).then(m => console.log(m.packOff() ?? "on"))`], { encoding: "utf8", env: { ...process.env, ...env } });
			assert.equal(off.stdout.trim(), Object.entries(env)[0].join("="));
		}
	} finally { fs.rmSync(dir, { recursive: true, force: true }); }
});

test("Pass 1 is skipped only for scenes their birth replays score alone, and a row that reaches for it is marked", () => {
	const scene = { name: "x", context: "server" };
	const noted = clocks => ({ ok: true, clocks });
	assert.equal(replaysAlone(scene, noted([{ server: { birth: { ticks: 4 } } }]), null), false, "no observed steps");
	assert.equal(replaysAlone({ ...scene, context: "loopback" }, noted([{ server: { birth: { ticks: 4 }, physicalSteps: {} } }]), null), false);
	assert.equal(replaysAlone(scene, { ok: false }, null), false);
	assert.equal(replaysAlone(scene, noted([{ server: { physicalSteps: {} } }]), null), false, "no birth witness");
	// (a birth witness phaseGroups cannot read keeps the scene's Pass 1: the replay step reports the error)
	assert.equal(replaysAlone(scene, noted([{ server: { birth: { ticks: 4, witness: {} }, physicalSteps: {} } }]), null), false);
	const state = { needed: false };
	const run = standInRun(state);
	assert.deepEqual(run.errors, []);
	assert.deepEqual(run.messages, []);
	assert.equal(state.needed, false);
	assert.throws(() => run.chunks, /needs the scene's Pass 1/);
	assert.equal(state.needed, true);
	const other = { needed: false };
	assert.throws(() => "witnesses" in standInRun(other));
	assert.equal(other.needed, true);
	assert.ok(!Object.hasOwn(skippedRun(), "physicsClock"));
});

test("boards share the worker budget fairly, a board whose process ended leaves the ledger, and the queue runs the longest job first", async () => {
	assert.equal(machineBudget(4000, 32), 2);
	assert.equal(machineBudget(64000, 32), 24);
	assert.equal(machineBudget(64000, 12), 4);
	assert.equal(machineBudget(64000, 8, 32), 8);
	assert.equal(machineBudget(6000, 32), 3);
	const dir = fs.mkdtempSync(path.join(os.tmpdir(), "board-pool-"));
	try {
		const env = { ...process.env, AV_BOARD_POOL_DIR: dir };
		delete env.AV_BOARD_WORKERS;
		fs.writeFileSync(path.join(dir, "slots.json"), JSON.stringify({ boards: { 999999: { started: 0 } } }));
		const me = joinPool({ env, budget: () => 24 });
		assert.equal(me.boards(), 1, "a board whose process ended stays in the ledger");
		assert.ok(me.share() < 24, "a new board starts below its share");
		await new Promise(resolve => setTimeout(resolve, 3000));
		assert.equal(me.share(), 24);
		// A second board (another process) is counted while it runs.
		const href = JSON.stringify(pathToFileURL(path.join(here, "board-pool.mjs")).href);
		const other = spawnSync(process.execPath, ["-e", `import(${href}).then(m => { const p = m.joinPool({ budget: () => 24 }); setTimeout(() => console.log(p.share()), 3000); })`], { encoding: "utf8", env });
		assert.equal(other.stdout.trim(), "12", other.stderr);
		me.leave();
		assert.deepEqual(Object.keys(JSON.parse(fs.readFileSync(path.join(dir, "slots.json"), "utf8")).boards), [], "the child's entry outlived it");
	} finally { fs.rmSync(dir, { recursive: true, force: true }); }
	const order = [], live = { now: 0, peak: 0 };
	const queue = jobQueue(() => 3, { maxPerProcess: 4 });
	const job = (name, weight, group, threads = 1) => queue.submit({ name, weight, group, threads, run: async (packet, given) => {
		order.push(packet.map(j => j.name).join("+") + "@" + given);
		live.now += given; live.peak = Math.max(live.peak, live.now);
		await new Promise(resolve => setTimeout(resolve, 5));
		live.now -= given;
		return packet.map(j => j.name.toUpperCase());
	} });
	const results = await Promise.all([job("light1", 1, "a"), job("heavy", 100, "a", 4), job("light2", 1, "a"), job("mid", 10, "b"), job("light3", 1, "b")]);
	assert.deepEqual(results, ["LIGHT1", "HEAVY", "LIGHT2", "MID", "LIGHT3"]);
	assert.equal(order[0], "heavy@3", "the heaviest goes first, on the threads free");
	assert.ok(live.peak <= 3, "over budget: " + live.peak);
	// Short jobs of one group share a process while the queue is long; a job of another group never joins them.
	const packets = [];
	const serial = jobQueue(() => 1, { maxPerProcess: 4 });
	await Promise.all([..."abcdef"].map(n => serial.submit({ weight: 1, group: "g", run: async packet => { packets.push(packet.length); return packet.map(() => n); } }))
		.concat(serial.submit({ weight: 1, group: "other", run: async packet => { packets.push("other" + packet.length); return [0]; } })));
	assert.ok(packets.some(n => n > 1), "no shared process: " + packets.join(", "));
	assert.ok(packets.includes("other1"), packets.join(", "));
	// Heavy-output jobs stay below maxPacketBytes rather than packing into one giant response.
	const sized = [];
	const capped = jobQueue(() => 1, { maxPerProcess: 8, maxPacketBytes: 100 });
	await Promise.all([1, 2, 3].map(n => capped.submit({ weight: 0.1, bytes: 60, group: "g", run: async packet => { sized.push(packet.length); return packet.map(() => n); } })));
	assert.deepEqual(sized, [1, 1, 1], "heavy-output jobs should not pack past maxPacketBytes: " + sized.join(", "));
});

test("atomic pool leases hold the sum of concurrent boards within the machine budget as boards join and leave", async () => {
	const dir = fs.mkdtempSync(path.join(os.tmpdir(), "board-pool-cap-"));
	const traceDir = path.join(dir, "trace");
	fs.mkdirSync(traceDir);
	try {
		const { spawn } = await import("node:child_process");
		const href = JSON.stringify(pathToFileURL(path.join(here, "board-pool.mjs")).href);
		const env = { ...process.env, AV_BOARD_POOL_DIR: dir, AV_BOARD_POOL_TRACE: traceDir };
		delete env.AV_BOARD_WORKERS;
		// Four concurrent processes sharing budget 10, two joining 200 ms late and one leaving early.
		const runChild = (jobs, delayMs) => new Promise((resolve, reject) => {
			const code = `import(${href}).then(async m => {
				if (${delayMs}) await new Promise(r => setTimeout(r, ${delayMs}));
				const p = m.joinPool({ budget: () => 10 });
				const q = m.jobQueue(p, { maxPerProcess: 1 });
				await Promise.all(Array.from({ length: ${jobs} }, (_, i) => q.submit({ weight: 5, group: "g" + i, run: async pk => { await new Promise(r => setTimeout(r, 40)); return pk.map(() => 1); } })));
				p.leave();
			})`;
			const c = spawn(process.execPath, ["-e", code], { env, windowsHide: true, stdio: ["ignore", "pipe", "pipe"] });
			let err = "";
			c.stderr.on("data", d => { err += d; });
			c.on("close", code => (code === 0 ? resolve() : reject(new Error(err || "exit " + code))));
		});
		await Promise.all([runChild(18, 0), runChild(8, 0), runChild(18, 200), runChild(14, 200)]);
		const events = [];
		for (const f of fs.readdirSync(traceDir).filter(f => f.endsWith(".trace"))) {
			const pid = f.replace(".trace", "");
			for (const line of fs.readFileSync(path.join(traceDir, f), "utf8").split("\n")) {
				const [t, n] = line.split(" ").map(Number);
				if (Number.isFinite(t) && Number.isFinite(n)) events.push({ t, pid, n });
			}
		}
		events.sort((a, b) => a.t - b.t);
		const now = new Map();
		let total = 0, max = 0;
		for (const e of events) { total += e.n - (now.get(e.pid) ?? 0); now.set(e.pid, e.n); if (total > max) max = total; }
		assert.ok(max > 0 && max <= 10, `concurrent pool workers peaked at ${max}, budget was 10`);
		// A board waiting with running === 0 when the budget is full must stay alive (no exit 13) until a slot frees.
		const holder = joinPool({ env, budget: () => 2 });
		assert.equal(holder.claim(0, 2, 2), 2);
		const waiterDone = new Promise((resolve, reject) => {
			const code = `import(${href}).then(async m => {
				const p = m.joinPool({ budget: () => 2 });
				const q = m.jobQueue(p, { maxPerProcess: 1 });
				const out = await q.submit({ weight: 1, group: "w", run: async pk => pk.map(() => "ok") });
				p.leave();
				console.log(out);
			})`;
			const c = spawn(process.execPath, ["-e", code], { env, windowsHide: true, stdio: ["ignore", "pipe", "pipe"] });
			let out = "", err = "";
			c.stdout.on("data", d => { out += d; });
			c.stderr.on("data", d => { err += d; });
			c.on("close", code => (code === 0 ? resolve(out.trim()) : reject(new Error(`exit ${code}: ${err}`))));
		});
		await new Promise(r => setTimeout(r, 350));
		holder.release(0, 0);
		holder.leave();
		assert.equal(await waiterDone, "ok");
	} finally { fs.rmSync(dir, { recursive: true, force: true }); }
});

test("a board waits for an exclusive timing session running or next in the queue, and only then", async () => {
	const ticket = (who, exclusive) => ({ who, shared: !exclusive, ...(exclusive ? { exclusive } : {}) });
	const status = (sim = {}, studio = {}) => ({ kinds: { sim: { holder: null, shared: [], queue: [], ...sim }, studio: { holder: null, shared: [], queue: [], ...studio } } });
	assert.equal(exclusiveSession(status()), null);
	assert.equal(exclusiveSession(status({ holder: ticket("lane-a"), queue: [ticket("lane-b"), ticket("lane-c", "timing")] })), null, "an exclusive session behind a shared one is not next");
	assert.equal(exclusiveSession(status({ queue: [{ ...ticket("lane-b"), waiting: "ram" }, ticket("lane-c", "timing")] })).who, "lane-c",
		"an exclusive session goes before a shared one waiting for RAM");
	assert.deepEqual(exclusiveSession(status({ queue: [ticket("playx-1", "PLAY-X timing")] })), { kind: "sim", who: "playx-1", reason: "PLAY-X timing", state: "next in the queue" });
	assert.deepEqual(exclusiveSession(status({}, { holder: ticket("studio-1", "fps") })), { kind: "studio", who: "studio-1", reason: "fps", state: "running" });
	assert.equal(exclusiveSession(status({}, { holder: { who: "r-interface", pid: 1 } })), null, "a Studio holder without a timing reason");
	assert.equal(exclusiveSession(null), null);

	assert.equal(yieldOff({}, {}), null);
	assert.equal(yieldOff({ "ignore-exclusive": true }, {}), "--ignore-exclusive");
	assert.equal(yieldOff({}, { AV_BOARD_YIELD: "0" }), "AV_BOARD_YIELD=0");
	assert.equal(yieldOff({}, { NODE_TEST_CONTEXT: "child-v8" }), "under node --test", "a test's board never waits, even with the train's variables stripped");
	assert.equal(yieldOff({}, { AV_SESSION_LEASE_SIM: "12:lock" }), "inside a session-queue session", "a board inside a session never waits on the queue it holds");
	assert.equal(yieldOff({}, { AV_MERGETRAIN: "1" }), "merge train or gate", "exclusive sessions wait for train work");
	assert.equal(yieldOff({}, { CI: "true" }), "CI");
	assert.equal(yieldOff({ ci: true }, {}), "--ci");
	assert.equal(yieldOff({}, { CARGO_MANIFEST_DIR: "r-engine" }), "started by cargo", "the train's land runs a board from cargo test");
	assert.equal(sessionYield({ "ignore-exclusive": true }, { env: {}, read: () => status() }), null);

	// Held while the session runs; one line when the wait starts and one when it ends; a status it cannot read holds nothing.
	let t = 0, reading = status({ holder: ticket("playx-1", "PLAY-X timing") });
	const lines = [];
	const gate = sessionYield({}, { env: {}, read: () => reading, log: line => lines.push(line), now: () => t, refreshMs: 5 });
	await gate.refresh();
	assert.equal(gate.held(), true);
	assert.equal(lines.length, 1);
	assert.ok(lines[0].startsWith("Board waits: exclusive sim session playx-1 (PLAY-X timing) is running;"), lines[0]);
	const waited = gate.wait();
	await new Promise(r => setTimeout(r, 20));
	assert.equal(lines.length, 1, "one line while it waits");
	t = 180_000;
	reading = status();
	await waited;
	assert.equal(gate.held(), false);
	assert.deepEqual(lines.slice(1), ["Board goes on: the exclusive session ended after 3 min of waiting."]);
	const broken = sessionYield({}, { env: {}, read: () => { throw new Error("no queue"); }, log: () => {}, now: () => 0 });
	await broken.refresh();
	assert.equal(broken.held(), false);

	// The job queue starts nothing while held, and everything once released.
	let held = true;
	const started = [];
	const wants = [];
	const pool = { share: () => 2, claim: (running, want) => Math.max(0, Math.min(want, 2 - running)), release: (running, queued) => wants.push(running + queued) };
	const queue = jobQueue(pool, { held: () => held });
	const done = Promise.all([1, 2, 3].map(n => queue.submit({ weight: 1, group: String(n), run: async packet => { started.push(n); return packet.map(() => n); } })));
	await new Promise(r => setTimeout(r, 50));
	assert.deepEqual(started, [], "a held queue started a job");
	assert.equal(queue.stats().queued, 3);
	assert.deepEqual(wants, [0], "a held board asks the ledger for no workers, once");
	held = false;
	assert.deepEqual(await done, [1, 2, 3]);
});
