// run.mjs's run modes that change no score: the auto-detach rule, --sweep-env's switch sets and table, --canary's
// selection. node --test tools/physics/run-modes.test.mjs
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { spawnSync } from "node:child_process";
import test from "node:test";
import { fileURLToPath } from "node:url";
import { boardMovers, canarySelection, compactMode, compactReport, foregroundReason, options, sweepMatrix, sweepTable, topPerfRows } from "./run.mjs";

const agent = { T3CODE_THREAD_ID: "thread-1" };

test("an interactive 200-scene run detaches; --ci, --fg, gates, the merge train, CI and job logs stay in the foreground", () => {
	const run = options(["run"]);
	assert.equal(foregroundReason(run, agent, { scenes: 200 }), null);
	assert.equal(foregroundReason(options(["run", "--ci", "--solver", "nextgen"]), agent, { scenes: 200 }), "--ci");
	assert.equal(foregroundReason(options(["run", "--fg"]), agent, { scenes: 200 }), "--fg");
	assert.equal(foregroundReason(options(["run", "--json", "x.json"]), agent, { scenes: 200 }), "--json");
	assert.equal(foregroundReason(options(["run", "--canary"]), agent, { scenes: 60 }), "--canary");
	assert.equal(foregroundReason(run, { ...agent, AV_ASYNC_SCORE: "0" }, { scenes: 200 }), "AV_ASYNC_SCORE=0");
	assert.equal(foregroundReason(run, { ...agent, AV_MERGETRAIN: "1" }, { scenes: 200 }), "merge train or gate");
	assert.equal(foregroundReason(run, { ...agent, GATE_OUT: "D:\\gate" }, { scenes: 200 }), "merge train or gate");
	assert.equal(foregroundReason(run, { ...agent, CI: "true" }, { scenes: 200 }), "CI");
	assert.equal(foregroundReason(run, { ...agent, AV_AGENT_JOB: "D:\\x.exit.json" }, { scenes: 200 }), "already an agent job");
	assert.equal(foregroundReason(options(["run", "--out", "d", "--previous", "p"]), agent, { scenes: 200 }), "a regression check");
	// merge-train-gates.mjs runs `run --solver both --r-engine <exe> --out <dir>` with the train's GATE_* environment.
	assert.equal(foregroundReason(options(["run", "--solver", "both", "--out", "d"]), { ...agent, GATE_WT: "w", GATE_PHYSICS_WT: "w" }, { scenes: 900 }), "merge train or gate");
	assert.equal(foregroundReason(run, {}, { scenes: 200 }), "not an agent session");
	assert.equal(foregroundReason(run, agent, { scenes: 20 }), "20 scenes");
	assert.equal(foregroundReason(options(["capture", "seed/ball-drop"]), agent, { scenes: 200 }), "not a scoring run");
	assert.equal(foregroundReason(options(["explain", "seed/ball-drop"]), agent, { scenes: 200 }), "not a scoring run");
	// Jobs from agent-job versions older than its AV_AGENT_JOB marker.
	for (const key of ["AGENT_JOB_LINE", "AGENT_JOB_CWD"]) assert.equal(foregroundReason(run, { ...agent, [key]: "x" }, { scenes: 200 }), "already an agent job");
});

test("a run a node script starts stays in the foreground, so the script finds its --out board when the run returns", () => {
	const out = options(["run", "contact", "--out", "board"]);
	for (const parents of [["node.exe"], ["node"], ["cmd.exe", "node.exe"], ["sh", "node"]])
		assert.equal(foregroundReason(out, agent, { scenes: 200, parents }), "started by a node script", parents.join(" > "));
	for (const parents of [["bash.exe"], ["pwsh.exe"], ["powershell.exe"], ["cmd.exe", "explorer.exe"], ["zsh"]])
		assert.equal(foregroundReason(out, agent, { scenes: 200, parents }), null, parents.join(" > "));
	assert.equal(foregroundReason(out, agent, { scenes: 200, parents: null }), "parent process unknown");
	// The lookup itself, from a child this test's node process starts the way a script would (spawnSync).
	const url = new URL("./run.mjs", import.meta.url).href;
	const child = spawnSync(process.execPath, ["--input-type=module", "-e", `const m = await import(${JSON.stringify(url)}); process.stdout.write(JSON.stringify(m.parentNames()));`], { encoding: "utf8", windowsHide: true, timeout: 60_000 });
	assert.equal(child.status, 0, child.stderr);
	const names = JSON.parse(child.stdout);
	assert.match(names[0], /^node(\.exe)?$/i, child.stdout);
	assert.equal(foregroundReason(out, agent, { scenes: 200, parents: names }), "started by a node script");
});

test("--sweep-env builds the base arm plus one arm per set; + joins switches, a bare name is 1, NAME= unsets", () => {
	assert.deepEqual(sweepMatrix(["R_ENGINE_A=1,R_ENGINE_B=1,R_ENGINE_C=1"]), [
		{ label: "base", env: {} },
		{ label: "R_ENGINE_A=1", env: { R_ENGINE_A: "1" } },
		{ label: "R_ENGINE_B=1", env: { R_ENGINE_B: "1" } },
		{ label: "R_ENGINE_C=1", env: { R_ENGINE_C: "1" } },
	]);
	assert.deepEqual(sweepMatrix(["R_ENGINE_A+R_ENGINE_B=2", "R_ENGINE_C=", "R_ENGINE_A=1+R_ENGINE_B=2"]).map(a => [a.label, a.env]), [
		["base", {}],
		["R_ENGINE_A=1+R_ENGINE_B=2", { R_ENGINE_A: "1", R_ENGINE_B: "2" }],
		["R_ENGINE_C=", { R_ENGINE_C: "" }],
	]);
	assert.deepEqual(options(["run", "--sweep-env", "R_ENGINE_X=1", "--sweep-env", "R_ENGINE_Y=0.5", "contact"]).sweep.map(a => a.label), ["base", "R_ENGINE_X=1", "R_ENGINE_Y=0.5"]);
	assert.throws(() => sweepMatrix(["PATH=1"]), /R_ENGINE_\* switches/);
	assert.throws(() => sweepMatrix(["R_ENGINE_PHYSICS_SOLVER=nextgen"]), /which the harness sets/);
	assert.throws(() => options(["run", "--sweep-env", "R_ENGINE_A=1", "--ci"]), /writes no scoreboard/);
	assert.throws(() => options(["run", "--sweep-env", "R_ENGINE_A=1", "--out", "d"]), /writes no scoreboard/);
	assert.throws(() => options(["capture", "--sweep-env", "R_ENGINE_A=1"]), /writes no scoreboard/);
});

test("the sweep table counts scenes that moved against the base arm", () => {
	const rows = statuses => statuses.map((status, i) => ({ name: "g/s" + i, status }));
	const totals = list => ({ exact: list.filter(s => s === "exact").length, "within-spread": list.filter(s => s === "within-spread").length, diverged: list.filter(s => s === "diverged").length, error: list.filter(s => s === "error").length });
	const base = ["exact", "diverged", "diverged", "error"], arm = ["diverged", "exact", "within-spread", "error"];
	const { lines, arms } = sweepTable([
		{ label: "base", env: {}, build: "abc", seconds: 10, totals: totals(base), rows: rows(base) },
		{ label: "R_ENGINE_A=1", env: { R_ENGINE_A: "1" }, build: "abc", seconds: 11, totals: totals(arm), rows: rows(arm) },
	]);
	assert.deepEqual(arms[1].better.map(m => m.name), ["g/s1", "g/s2"]);
	assert.deepEqual(arms[1].worse.map(m => `${m.name} ${m.from}→${m.to}`), ["g/s0 exact→diverged"]);
	assert.match(lines[3], /^R_ENGINE_A=1\s+1\s+1\s+1\s+1\s+2\s+1\s+11 s$/);
});

test("--canary picks about 60 scenes over every group, skips timing workloads and mixes matched scenes with gaps", () => {
	const items = [];
	for (const [group, n] of [["contact", 200], ["drop", 50], ["seed", 5], ["perf", 7], ["tiny", 1]])
		for (let i = 0; i < n; i++) items.push({ name: `${group}/s${i}`, tags: new Set(group === "perf" ? ["perf"] : []) });
	const matched = new Set(items.filter((_, i) => i % 2 === 0).map(s => s.name));
	const picked = canarySelection(items, { matched, gaps: new Set() });
	assert.equal(picked.length, 60);
	const groups = new Set(picked.map(s => s.name.split("/")[0]));
	assert.deepEqual([...groups].sort(), ["contact", "drop", "seed", "tiny"]);
	const contact = picked.filter(s => s.name.startsWith("contact/"));
	assert.ok(contact.length > 30 && contact.length < 50, String(contact.length));
	assert.ok(contact.some(s => matched.has(s.name)) && contact.some(s => !matched.has(s.name)));
	assert.deepEqual(canarySelection(items, { matched }).map(s => s.name), picked.map(s => s.name), "the same set every time");
	assert.equal(canarySelection(items.slice(0, 10)).length, 10);
	const untaken = new Set(items.filter(s => s.name.startsWith("drop/")).map(s => s.name));
	assert.ok(!canarySelection(items, { untaken }).some(s => s.name.startsWith("drop/")), "scenes the board lists without truth are skipped");
});

test("compactReport caps terminal output, keeps errors and Next: intact, saves every line to board.txt, and honors --full / AV_COMPACT_BOARD=0", () => {
	const dir = fs.mkdtempSync(path.join(os.tmpdir(), "compact-board-test-"));
	try {
		assert.equal(compactMode(options(["run"]), {}), true);
		assert.equal(compactMode(options(["run", "--full"]), {}), false);
		assert.equal(compactMode(options(["explain", "seed/ball-drop"]), {}), false);
		assert.equal(compactMode(options(["run"]), { AV_COMPACT_BOARD: "0" }), false);

		const boardFile = path.join(dir, "board.txt");
		const origLog = console.log, origErr = console.error;
		const out = [], err = [];
		const captureOrig = fn => {
			console.log = (...a) => out.push(a.join(" "));
			console.error = (...a) => err.push(a.join(" "));
			try { fn(); } finally { console.log = origLog; console.error = origErr; }
		};

		const longErr = "WARNING: " + "e".repeat(340);
		const longSummary = "1602 scenarios: " + "s".repeat(320);
		captureOrig(() => {
			const done = compactReport(boardFile, { full: false, max: 12, env: {} });
			try {
				console.error(longErr);
				done.section(
					["10 regressions against the previous board:", ...Array.from({ length: 10 }, (_, i) => `  reg/s${i}: lost match exact → diverged`)],
					["10 regressions against the previous board (top 5):", ...Array.from({ length: 5 }, (_, i) => `  reg/s${i}: lost match exact → diverged`)],
				);
				console.log(longSummary);
				console.log("Used 1602 full references.");
				console.log("band-scored: 18 (0 outside)");
				for (let i = 0; i < 20; i++) console.log(`detail/row-${i}: extra line ${i}`);
				console.log("Next: node tools/physics/run.mjs explain reg/s0");
			} finally {
				done();
			}
		});

		assert.deepEqual(err, [longErr], "error lines are never truncated");
		assert.ok(out.includes(longSummary), "scenarios summary line is never truncated");
		assert.match(out.at(-1), /^Next: /, "Next: stays the final terminal line");
		assert.match(out.at(-2), /^\.\.\. \d+ more lines in .*board\.txt \(--full prints them here; AV_COMPACT_BOARD=0 always does\)$/);
		assert.ok(out.length + err.length <= 13, `terminal lines bounded (${out.length + err.length})`);
		const saved = fs.readFileSync(boardFile, "utf8");
		assert.ok(saved.includes("reg/s9: lost match"), "board.txt keeps every omitted regression");
		assert.ok(saved.includes("detail/row-19: extra line 19"), "board.txt keeps every omitted detail line");

		// AV_COMPACT_BOARD=0 and --full restore exact full output and write no board.txt.
		for (const [label, opts] of [["env", { full: false, env: { AV_COMPACT_BOARD: "0" } }], ["flag", { full: true, env: {} }]]) {
			const fullFile = path.join(dir, `unused-${label}.txt`);
			const fullOut = [];
			console.log = (...a) => fullOut.push(a.join(" "));
			try {
				const done = compactReport(fullFile, opts);
				assert.equal(done.active, false);
				done.section(["line-a", "line-b", "line-c"], ["line-a"]);
				done();
			} finally { console.log = origLog; }
			assert.deepEqual(fullOut, ["line-a", "line-b", "line-c"], label);
			assert.equal(fs.existsSync(fullFile), false, `${label} writes no board.txt`);
		}
	} finally {
		fs.rmSync(dir, { recursive: true, force: true });
	}
});

test("boardMovers ranks regressions worst-first and improvements best-first, and ignores truth-changed scenes", () => {
	const mk = (name, status, frame, pos, extra = {}) => ({
		name, status, source: "s1", reference: { sha256: "t1" },
		...(frame != null ? { first: { frame } } : {}),
		...(pos != null ? { max: { position: pos, rotation: 0 } } : {}),
		...extra,
	});
	const prior = [
		mk("a/lost", "exact", null, 0),
		mk("b/earlier-small", "diverged", 20, 1),
		mk("c/earlier-big", "diverged", 50, 1),
		mk("d/peak-big", "diverged", 10, 0.1),
		mk("e/peak-small", "diverged", 10, 0.2),
		mk("f/gained", "diverged", 5, 2.0),
		mk("g/later-big", "diverged", 5, 1.0),
		mk("h/later-small", "diverged", 5, 1.0),
		mk("i/lower-peak", "diverged", 5, 2.0),
		mk("j/truth-changed", "diverged", 5, 2.0, { reference: { sha256: "old" } }),
	];
	const cand = [
		mk("a/lost", "diverged", 3, 0.5),
		mk("b/earlier-small", "diverged", 18, 1),
		mk("c/earlier-big", "diverged", 10, 1),
		mk("d/peak-big", "diverged", 10, 2.0),
		mk("e/peak-small", "diverged", 10, 0.5),
		mk("f/gained", "exact", null, 0),
		mk("g/later-big", "diverged", 40, 1.0),
		mk("h/later-small", "diverged", 10, 1.0),
		mk("i/lower-peak", "diverged", 5, 0.2),
		mk("j/truth-changed", "exact", null, 0, { reference: { sha256: "new" } }),
	];
	const found = [
		{ name: "e/peak-small", kind: "peak position", base: 0.2, candidate: 0.5 },
		{ name: "b/earlier-small", kind: "earlier divergence", base: 20, candidate: 18 },
		{ name: "d/peak-big", kind: "peak position", base: 0.1, candidate: 2.0 },
		{ name: "c/earlier-big", kind: "earlier divergence", base: 50, candidate: 10 },
		{ name: "a/lost", kind: "lost match", base: "exact", candidate: "diverged" },
	];
	const { regressions: regs, improvements } = boardMovers(cand, prior, found);
	assert.deepEqual(regs.map(r => r.name), ["a/lost", "c/earlier-big", "b/earlier-small", "d/peak-big", "e/peak-small"]);
	assert.deepEqual(improvements.map(r => `${r.name}:${r.kind}`), [
		"f/gained:gained match",
		"g/later-big:later divergence",
		"h/later-small:later divergence",
		"i/lower-peak:lower peak position",
	]);
});

test("topPerfRows prioritizes flagged rows then slowest ratios/ms, and sweepTable caps movers when maxMovers is given", () => {
	const ok = { status: "comparable" };
	const perfRows = [
		{ name: "p/fast", perf: { ratio: 0.1, rEngineMs: 5, host: ok } },
		{ name: "p/slow1", perf: { ratio: 0.9, rEngineMs: 50, host: ok } },
		{ name: "p/flag", perf: { ratio: 0.2, rEngineMs: 10, host: { status: "heavy-load", cpuBusyRange: [70, 92] } } },
		{ name: "p/slow2", perf: { ratio: 0.7, rEngineMs: 40, host: ok } },
		{ name: "p/slow3", perf: { ratio: 0.5, rEngineMs: 30, host: ok } },
		{ name: "p/slow4", perf: { ratio: 0.4, rEngineMs: 20, host: ok } },
		{ name: "p/slow5", perf: { ratio: 0.3, rEngineMs: 15, host: ok } },
	];
	assert.deepEqual(topPerfRows(perfRows, 5).map(r => r.name), ["p/flag", "p/slow1", "p/slow2", "p/slow3", "p/slow4"]);

	const mkRows = statuses => statuses.map((status, i) => ({ name: `g/s${i}`, status }));
	const base = Array(8).fill("diverged"), arm = Array(8).fill("exact");
	const compactSweep = sweepTable([
		{ label: "base", env: {}, build: "abc", seconds: 1, totals: { exact: 0, "within-spread": 0, diverged: 8, error: 0 }, rows: mkRows(base) },
		{ label: "R_ENGINE_X=1", env: { R_ENGINE_X: "1" }, build: "abc", seconds: 1, totals: { exact: 8, "within-spread": 0, diverged: 0, error: 0 }, rows: mkRows(arm) },
	], { maxMovers: 5 });
	assert.match(compactSweep.lines.at(-1), /g\/s4 \(diverged→exact\), and 3 more$/);
});

test("compact board mode leaves scoreboard.json, scoreboard.index.json and scoreboard.md identical, writes board.txt, and stays compatible with clusters/land-check/regressions/both", (t) => {
	const here = path.dirname(fileURLToPath(import.meta.url));
	const rEngine = process.env.R_ENGINE_BIN || path.join(here, "../../target/release", process.platform === "win32" ? "r-engine.exe" : "r-engine");
	if (!fs.existsSync(rEngine)) return t.skip("set R_ENGINE_BIN to a built r-engine");
	const names = ["drop/block-flat-low", "events/touch-mute", "shapes/cylinder-on-cylinder"];
	const dir = fs.mkdtempSync(path.join(os.tmpdir(), "compact-board-e2e-"));
	try {
		const env = Object.fromEntries(Object.entries(process.env).filter(([k]) => !/^GATE_|^AV_MERGE_?TRAIN|^AV_COMPACT_BOARD/i.test(k)));
		const stripMtime = raw => { const o = JSON.parse(raw); delete o.scoreboard.mtimeMs; return JSON.stringify(o); };
		const runArm = (arm, extraArgs, extraEnv) => {
			const outDir = path.join(dir, arm);
			const res = spawnSync(process.execPath, [path.join(here, "run.mjs"), "run", "--fg", "--solver", "nextgen", ...names, "--r-engine", rEngine, "--out", outDir, ...extraArgs],
				{ encoding: "utf8", env: { ...env, AV_SCORE_CACHE: "0", ...extraEnv } });
			assert.equal(res.status, 0, res.stdout + res.stderr);
			return {
				outDir,
				out: res.stdout,
				json: fs.readFileSync(path.join(outDir, "scoreboard.json")),
				index: stripMtime(fs.readFileSync(path.join(outDir, "scoreboard.index.json"), "utf8")),
				md: fs.readFileSync(path.join(outDir, "scoreboard.md")),
				boardTxt: fs.existsSync(path.join(outDir, "board.txt")) ? fs.readFileSync(path.join(outDir, "board.txt"), "utf8") : null,
			};
		};
		const compact = runArm("compact", [], {});
		const fullFlag = runArm("full-flag", ["--full"], {});
		const envOff = runArm("env-off", [], { AV_COMPACT_BOARD: "0" });
		assert.ok(compact.json.equals(envOff.json), "scoreboard.json byte-identical");
		assert.equal(compact.index, envOff.index, "scoreboard.index.json identical (modulo mtimeMs)");
		assert.ok(compact.md.equals(envOff.md), "scoreboard.md byte-identical");
		assert.ok(fullFlag.json.equals(envOff.json), "--full scoreboard.json byte-identical");
		assert.ok(compact.boardTxt != null && compact.boardTxt.includes("3 scenarios:"), "board.txt saved in compact mode");
		assert.equal(fullFlag.boardTxt, null, "--full does not write board.txt");
		assert.equal(envOff.boardTxt, null, "AV_COMPACT_BOARD=0 does not write board.txt");
		assert.match(compact.out, /^3 scenarios: /m);
		assert.match(compact.out.trim().split(/\r?\n/).at(-1), /^Next: /);

		// Downstream tools (regressions.mjs, clusters.mjs, land-check.mjs) parse compact boards identically.
		const reg = spawnSync(process.execPath, [path.join(here, "regressions.mjs"), envOff.outDir, compact.outDir], { encoding: "utf8", env });
		assert.equal(reg.status, 0, reg.stdout + reg.stderr);
		const cl = spawnSync(process.execPath, [path.join(here, "clusters.mjs"), compact.outDir], { encoding: "utf8", env });
		assert.equal(cl.status, 0, cl.stdout + cl.stderr);
		const lc = spawnSync(process.execPath, [path.join(here, "land-check.mjs"), "--base", envOff.outDir, "--candidate", compact.outDir, "--off", compact.outDir], { encoding: "utf8", env });
		assert.equal(lc.status, 0, lc.stdout + lc.stderr);
		assert.match(lc.stdout, /^LAND-CHECK: PASS/m);

		// --solver both keeps every scoreboard JSON identical and ends with the nextgen comparison row.
		const bothCompact = path.join(dir, "both-compact"), bothOff = path.join(dir, "both-off");
		const b1 = spawnSync(process.execPath, [path.join(here, "run.mjs"), "run", "--fg", "--solver", "both", ...names, "--r-engine", rEngine, "--out", bothCompact],
			{ encoding: "utf8", env: { ...env, AV_SCORE_CACHE: "0" } });
		const b2 = spawnSync(process.execPath, [path.join(here, "run.mjs"), "run", "--fg", "--solver", "both", ...names, "--r-engine", rEngine, "--out", bothOff],
			{ encoding: "utf8", env: { ...env, AV_SCORE_CACHE: "0", AV_COMPACT_BOARD: "0" } });
		assert.equal(b1.status, 0, b1.stdout + b1.stderr);
		assert.equal(b2.status, 0, b2.stdout + b2.stderr);
		for (const rel of ["scoreboard.json", "legacy/scoreboard.json", "nextgen/scoreboard.json"])
			assert.ok(fs.readFileSync(path.join(bothCompact, rel)).equals(fs.readFileSync(path.join(bothOff, rel))), `${rel} differs`);
		assert.match(b1.stdout.trim().split(/\r?\n/).at(-1), /^\| nextgen \| /, "merge-train-gates tail line preserved");
		assert.doesNotMatch(b1.stdout, /^Next: /m, "duplicate child Next: lines suppressed in compact --solver both");
	} finally {
		fs.rmSync(dir, { recursive: true, force: true });
	}
});
