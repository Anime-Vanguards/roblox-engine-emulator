// run.mjs's run modes that change no score: the auto-detach rule, --sweep-env's switch sets and table, --canary's
// selection. node --test tools/physics/run-modes.test.mjs
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import test from "node:test";
import { canarySelection, foregroundReason, options, sweepMatrix, sweepTable } from "./run.mjs";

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
	// merge-train-gates.mjs runs `run --solver both --ree <exe> --out <dir>` with the train's GATE_* environment.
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
	assert.deepEqual(sweepMatrix(["REE_A=1,REE_B=1,REE_C=1"]), [
		{ label: "base", env: {} },
		{ label: "REE_A=1", env: { REE_A: "1" } },
		{ label: "REE_B=1", env: { REE_B: "1" } },
		{ label: "REE_C=1", env: { REE_C: "1" } },
	]);
	assert.deepEqual(sweepMatrix(["REE_A+REE_B=2", "REE_C=", "REE_A=1+REE_B=2"]).map(a => [a.label, a.env]), [
		["base", {}],
		["REE_A=1+REE_B=2", { REE_A: "1", REE_B: "2" }],
		["REE_C=", { REE_C: "" }],
	]);
	assert.deepEqual(options(["run", "--sweep-env", "REE_X=1", "--sweep-env", "REE_Y=0.5", "contact"]).sweep.map(a => a.label), ["base", "REE_X=1", "REE_Y=0.5"]);
	assert.throws(() => sweepMatrix(["PATH=1"]), /REE_\* switches/);
	assert.throws(() => sweepMatrix(["REE_PHYSICS_SOLVER=nextgen"]), /which the harness sets/);
	assert.throws(() => options(["run", "--sweep-env", "REE_A=1", "--ci"]), /writes no scoreboard/);
	assert.throws(() => options(["run", "--sweep-env", "REE_A=1", "--out", "d"]), /writes no scoreboard/);
	assert.throws(() => options(["capture", "--sweep-env", "REE_A=1"]), /writes no scoreboard/);
});

test("the sweep table counts scenes that moved against the base arm", () => {
	const rows = statuses => statuses.map((status, i) => ({ name: "g/s" + i, status }));
	const totals = list => ({ exact: list.filter(s => s === "exact").length, "within-spread": list.filter(s => s === "within-spread").length, diverged: list.filter(s => s === "diverged").length, error: list.filter(s => s === "error").length });
	const base = ["exact", "diverged", "diverged", "error"], arm = ["diverged", "exact", "within-spread", "error"];
	const { lines, arms } = sweepTable([
		{ label: "base", env: {}, build: "abc", seconds: 10, totals: totals(base), rows: rows(base) },
		{ label: "REE_A=1", env: { REE_A: "1" }, build: "abc", seconds: 11, totals: totals(arm), rows: rows(arm) },
	]);
	assert.deepEqual(arms[1].better.map(m => m.name), ["g/s1", "g/s2"]);
	assert.deepEqual(arms[1].worse.map(m => `${m.name} ${m.from}→${m.to}`), ["g/s0 exact→diverged"]);
	assert.match(lines[3], /^REE_A=1\s+1\s+1\s+1\s+1\s+2\s+1\s+11 s$/);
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
