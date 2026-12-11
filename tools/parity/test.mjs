// Tests of the parity runner (run.mjs): its line diff against the table over every line that it replaced, and what it
// reads from one `r-engine run --batch` against an `r-engine run` process for each probe.
//
//   R_ENGINE_TEST_BINARY=<r-engine> node --test tools/parity/test.mjs     (tests/standalone.rs runs it with the build's r-engine)

import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import test from "node:test";
import { aloneTimeoutMs, batchWorkers, diffLines, probeNames, probeOptions, rEngineRun, rEngineRunLoopback, runBatch, longestFirst, runInREngine, workerCap } from "./run.mjs";

// The diff as it was: the table over all the lines of both
function tableDiff(expected, actual) {
	const n = expected.length, m = actual.length;
	const table = Array.from({ length: n + 1 }, () => new Uint32Array(m + 1));
	for (let i = n - 1; i >= 0; i--) {
		for (let j = m - 1; j >= 0; j--) {
			table[i][j] = expected[i] === actual[j] ? table[i + 1][j + 1] + 1 : Math.max(table[i + 1][j], table[i][j + 1]);
		}
	}
	const out = [];
	let i = 0, j = 0;
	while (i < n || j < m) {
		if (i < n && j < m && expected[i] === actual[j]) out.push([" ", i++, j++]);
		else if (j < m && (i === n || table[i][j + 1] >= table[i + 1][j])) out.push(["+", null, j++]);
		else out.push(["-", i++, null]);
	}
	return out;
}

test("the line diff is the one a table over every line gives, and equal outputs need no table", () => {
	// (a fixed sequence: few distinct lines, so that most pairs of outputs have several longest common subsequences)
	let seed = 0x2f6e2b1;
	const next = bound => {
		seed = (Math.imul(seed, 1103515245) + 12345) >>> 0;
		return (seed >>> 8) % bound;
	};
	const lines = (length, letters) => Array.from({ length }, () => "abcdef"[next(letters)]);
	for (let round = 0; round < 4000; round++) {
		const letters = 1 + next(5);
		const expected = lines(next(11), letters);
		// (now and then the same lines, with a line changed, added or dropped at one place)
		const actual = next(3) === 0 ? lines(next(11), letters) : expected.slice();
		if (next(3) > 0 && actual.length) actual.splice(next(actual.length), next(2), ...lines(next(3), letters));
		assert.deepEqual(diffLines(expected, actual), tableDiff(expected, actual), `${expected.join("")} against ${actual.join("")}`);
	}
	// 200,000 equal lines: the table would be 160 GB
	const many = Array.from({ length: 200_000 }, (_, index) => `line ${index}`);
	const same = diffLines(many, many.slice());
	assert.equal(same.length, many.length);
	assert.deepEqual(same[199_999], [" ", 199_999, 199_999]);
	assert.deepEqual(diffLines([], []), []);
});

test("a run in a process of its own is given its own cap and half a minute, and always some cap", () => {
	const run = (...args) => ({ seconds: 300, args });
	assert.equal(aloneTimeoutMs(run(), {}), (600 + 20 * 300) * 1000 + 30_000, "the process's default cap");
	assert.equal(aloneTimeoutMs({ seconds: 120, args: [] }, {}), (600 + 20 * 120) * 1000 + 30_000);
	assert.equal(aloneTimeoutMs(run("--max-wall-seconds", "0.35"), {}), 350 + 30_000, "the run's own");
	assert.equal(aloneTimeoutMs(run(), { R_ENGINE_MAX_WALL_SECONDS: "40" }), 40_000 + 30_000, "the environment's");
	assert.equal(aloneTimeoutMs(run("--max-wall-seconds", "7"), { R_ENGINE_MAX_WALL_SECONDS: "40" }), 7_000 + 30_000, "the run's own first");
	// (no cap of its own: this process still has one)
	assert.equal(aloneTimeoutMs(run("--max-wall-seconds", "0"), {}), (600 + 20 * 300) * 1000 + 30_000);
	assert.equal(aloneTimeoutMs(run(), { R_ENGINE_MAX_WALL_SECONDS: "0" }), (600 + 20 * 300) * 1000 + 30_000);
	assert.equal(aloneTimeoutMs(run(), { R_ENGINE_RUN_TIMEOUT_MS: "150" }), 150, "an override");
	assert.equal(aloneTimeoutMs(run(), { R_ENGINE_RUN_TIMEOUT_MS: "0" }), (600 + 20 * 300) * 1000 + 30_000, "0 is no override");
	assert.equal(aloneTimeoutMs(run("--max-wall-seconds", "1e12"), {}), 2_147_483_647, "what a timer takes at most");
});

test("a batch gets a worker for every twelve runs, twelve at most and no more than the processors", () => {
	assert.deepEqual([2, 12, 13, 23, 36, 37, 228].map(runs => batchWorkers(runs, 4, workerCap(undefined))), [1, 1, 2, 2, 3, 4, 4]);
	assert.deepEqual([23, 228].map(runs => batchWorkers(runs, 2, workerCap(undefined))), [2, 2]);
	assert.equal(batchWorkers(228, 1, workerCap(undefined)), 1);
	assert.deepEqual([93, 133, 144, 145, 228, 346].map(runs => batchWorkers(runs, 16, workerCap(undefined))), [8, 12, 12, 12, 12, 12]);
	assert.equal(batchWorkers(346, 10, workerCap(undefined)), 10);
});

test("R_ENGINE_PARITY_WORKERS caps a batch's workers, and anything but a whole number from 1 up leaves the cap of twelve", () => {
	assert.equal(batchWorkers(346, 16, workerCap("4")), 4);
	assert.equal(batchWorkers(346, 32, workerCap(" 20 ")), 20);
	assert.equal(batchWorkers(23, 16, workerCap("4")), 2);
	for (const value of [undefined, "", "0", "-3", "2.5", "many"]) assert.equal(workerCap(value), 12, String(value));
});

test("a batch starts its runs with a script timeout first and keeps the others in their order", () => {
	const job = (id, args = []) => ({ id, args: ["--roots", "x", ...args] });
	const jobs = [job("a"), job("b", ["--script-timeout", "0.3"]), job("c"), job("d", ["--script-timeout", "1"]), job("e")];
	assert.deepEqual(longestFirst(jobs).map(j => j.id), ["b", "d", "a", "c", "e"]);
	assert.deepEqual(jobs.map(j => j.id), ["a", "b", "c", "d", "e"], "the caller's list is left as it was");
	const timed = rEngineRun("timeout_points", os.tmpdir(), false, false);
	assert(timed.args.includes("--script-timeout"), "timeout_points runs with its script timeout");
});

test("the paired character tools and spawn probes stand on the captured floor", t => {
	const scratch = fs.mkdtempSync(path.join(os.tmpdir(), "r-engine-parity-floor-"));
	t.after(() => fs.rmSync(scratch, { recursive: true, force: true }));
	for (const name of ["character_tools", "character_spawn"]) {
		const { args } = rEngineRunLoopback(name, scratch);
		const project = args.indexOf("--rojo");
		assert.notEqual(project, -1, name);
		const floor = JSON.parse(fs.readFileSync(args[project + 1], "utf8")).tree.Workspace.Baseplate;
		assert.equal(floor.$className, "Part");
		assert.equal(floor.$properties.Anchored, true);
		assert.deepEqual(floor.$properties.Size, [512, 4, 512]);
		assert.deepEqual(floor.$properties.Position, [0, -2, 0]);
	}
});

const rEngine = process.env.R_ENGINE_TEST_BINARY;

test("probes read from one batch as from a process each, and the batch writes no file", { skip: rEngine ? false : "R_ENGINE_TEST_BINARY names no r-engine" }, () => {
	const root = fs.mkdtempSync(path.join(os.tmpdir(), "r-engine-parity-test-"));
	const [batchScratch, aloneScratch] = [path.join(root, "batch"), path.join(root, "alone")];
	for (const folder of [batchScratch, aloneScratch]) fs.mkdirSync(folder);
	// (the runs' state, kept out of the checkout the binary is in)
	const state = process.env.R_INTERFACE_STATE_DIR;
	process.env.R_INTERFACE_STATE_DIR = path.join(root, "state");
	try {
		// The first probe with each option that changes a run's arguments, and three with none. (Not the script timeout's:
		// its probe spends 17 s in timeouts, and tests/parity.rs holds it, as a batch's job, to what a client printed.)
		const names = probeNames();
		const chosen = new Set(names.filter(name => Object.keys(probeOptions(name)).length === 0).slice(0, 3));
		for (const wanted of [options => options.identity === "4", options => options.studio === "false", options => options.context === "edit", options => options.flag, options => options.topbar]) {
			const name = names.find(candidate => wanted(probeOptions(candidate)));
			if (name) chosen.add(name);
		}
		assert.ok(chosen.size >= 4, `probes with options to run: ${[...chosen].join(", ")}`);
		const runs = Object.fromEntries([...chosen].map(name => [name, rEngineRun(name, batchScratch)]));
		// (a run whose arguments r-engine refuses: its job has no summary, so it is read from a process of its own)
		runs["refused-arguments"] = { harness: path.join(batchScratch, "refused-arguments.luau"), text: "return function() end\n", seconds: 300, args: ["--roots", path.join(batchScratch, "empty"), "--seconds", "soon"] };
		const batched = runBatch(rEngine, runs);
		assert.deepEqual(fs.readdirSync(batchScratch).sort(), ["empty", "refused-arguments.luau"], "the batch wrote no harness; the refused run's own process did");
		for (const name of chosen) {
			const alone = runInREngine(name, rEngine, aloneScratch);
			assert.deepEqual(batched[name], alone, name);
			assert.deepEqual(alone.errors, [], `${name} finished`);
			assert.ok(alone.lines.length > 0, `${name} printed`);
		}
		assert.deepEqual(batched["refused-arguments"].lines, []);
		assert.match(batched["refused-arguments"].errors[0], /^r-engine exited 1: .*--seconds/);

		// Duplicate explicit probe names passed as an array must each execute and keep their own results.
		const first = [...chosen][0];
		const dupRuns = [rEngineRun(first, batchScratch), rEngineRun(first, batchScratch)];
		const dupResults = runBatch(rEngine, dupRuns);
		assert.equal(dupResults.length, 2, "duplicate probe entries are preserved");
		assert.deepEqual(dupResults[0], dupResults[1]);
		assert.deepEqual(dupResults[0], batched[first]);

		// A job exceeding its per-job output cap inside --batch is rejected cleanly and falls back to runAlone.
		const empty = path.join(batchScratch, "empty");
		const loudRun = {
			harness: path.join(batchScratch, "loud.luau"),
			text: "return function() for i = 1, 20 do print(string.rep('x', 1024)) end print('@done') end\n",
			seconds: 5,
			args: ["--roots", empty, "--seconds", "5", "--max-output-bytes", "4096"],
		};
		const quietRun = {
			harness: path.join(batchScratch, "quiet.luau"),
			text: "return function() print('ok') print('@done') end\n",
			seconds: 5,
			args: ["--roots", empty, "--seconds", "5"],
		};
		const capped = runBatch(rEngine, [loudRun, quietRun]);
		assert.equal(capped.length, 2);
		assert.deepEqual(capped[1].lines, ["ok"]);
		assert.equal(capped[0].lines.length, 20, "capped batch job fell back to one-shot runAlone");

		// An independent per-probe wall-clock deadline fires even with `--script-timeout 0` (so one stuck probe cannot
		// hang the batch and sibling probes still return from the batch).
		const hungRun = {
			harness: path.join(batchScratch, "hung.luau"),
			text: "return function() while true do end end\n",
			seconds: 5,
			args: ["--roots", empty, "--seconds", "5", "--script-timeout", "0", "--max-wall-seconds", "0.35"],
		};
		const wallStarted = Date.now();
		const wallRes = runBatch(rEngine, [hungRun, quietRun]);
		assert.ok(Date.now() - wallStarted < 15_000, "per-probe wall-clock cap aborted hung batch job promptly");
		assert.deepEqual(wallRes[1].lines, ["ok"]);
		assert.ok(wallRes[0].errors.length > 0, "hung probe reports failure after fallback");

		// Supervisor wall-clock timeout on the batched `spawnSync` kills a slow batch process and falls back to runAlone.
		const prevTimeout = process.env.R_ENGINE_BATCH_TIMEOUT_MS;
		process.env.R_ENGINE_BATCH_TIMEOUT_MS = "150";
		try {
			const slowBatch = {
				harness: path.join(batchScratch, "slow.luau"),
				text: "return function() print('recovered') print('@done') end\n",
				seconds: 5,
				args: ["--roots", empty, "--seconds", "5"],
			};
			const supStarted = Date.now();
			const supRes = runBatch(rEngine, [hungRun, slowBatch]);
			assert.ok(Date.now() - supStarted < 15_000, "supervisor timeout killed hung batch promptly");
			assert.deepEqual(supRes[1].lines, ["recovered"], "non-hung probe succeeded via runAlone fallback");
		} finally {
			if (prevTimeout === undefined) delete process.env.R_ENGINE_BATCH_TIMEOUT_MS;
			else process.env.R_ENGINE_BATCH_TIMEOUT_MS = prevTimeout;
		}

		// A run in a process of its own that never ends (no cap of its own: `--max-wall-seconds 0`) is stopped by this
		// process and reported as failed. Before, the one-shot fallback had no timeout and held its caller for ever.
		const prevAlone = process.env.R_ENGINE_RUN_TIMEOUT_MS;
		process.env.R_ENGINE_RUN_TIMEOUT_MS = "1500";
		try {
			const endless = { ...hungRun, harness: path.join(batchScratch, "endless.luau"), args: ["--roots", empty, "--seconds", "5", "--script-timeout", "0", "--max-wall-seconds", "0"] };
			const aloneStarted = Date.now();
			const [stopped] = runBatch(rEngine, [endless]);
			assert.ok(Date.now() - aloneStarted < 20_000, "the endless run was stopped");
			assert.deepEqual(stopped.lines, []);
			assert.match(stopped.errors.join("\n"), /did not end within 1\.5 s on the clock and was stopped/);
		} finally {
			if (prevAlone === undefined) delete process.env.R_ENGINE_RUN_TIMEOUT_MS;
			else process.env.R_ENGINE_RUN_TIMEOUT_MS = prevAlone;
		}
	} finally {
		if (state === undefined) delete process.env.R_INTERFACE_STATE_DIR;
		else process.env.R_INTERFACE_STATE_DIR = state;
		fs.rmSync(root, { recursive: true, force: true, maxRetries: 10, retryDelay: 100 });
	}
});
