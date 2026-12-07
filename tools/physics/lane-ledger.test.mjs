import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import test from "node:test";
import { boardMetrics, readBoard } from "./clusters.mjs";
import { boardBatch, laneOfSummary, ledger as laneLedger, ledgerMarkdown, saveStore, START } from "./lane-ledger.mjs";

const ledger = (dir, home, opts) => laneLedger(dir, home, { boardMetrics, readBoard }, opts);

test("an entry's lane is the first lane-shaped word of its summary", () => {
	assert.equal(laneOfSummary("FLOAT-O L1: balls take Studio's float32 mass"), "FLOAT-O");
	assert.equal(laneOfSummary("L6 CORE Resize + CenterOfMass"), "L6");
	assert.equal(laneOfSummary("L4-HUMANOID: NextGen Humanoid support is a force"), "L4-HUMANOID");
	assert.equal(laneOfSummary("L2: a part takes its MaterialVariant's properties"), "L2");
	assert.equal(laneOfSummary("CORE-O moved-load r2"), "CORE-O");
	assert.equal(laneOfSummary("JOBS-1 WP-5: compact output"), "JOBS-1");
	assert.equal(laneOfSummary("Recorder: filter sampled bones"), "other");
	assert.equal(laneOfSummary("A model file that leaves out"), "other");
	assert.equal(laneOfSummary(""), "other");
});

test("a board's batch comes from its train path", () => {
	assert.deepEqual(boardBatch("D:\\work\\train\\batches\\20261207-221505\\t1\\physics-candidate\\nextgen\\scoreboard.json"),
		{ id: "20261207-221505", json: `D:\\work\\train\\batches\\20261207-221505${path.sep}batch.json` });
	assert.deepEqual(boardBatch("/t/verify/20261207-054654-03376f981d/v1-03376f981d/physics-candidate"), { id: "20261207-054654", json: null });
	assert.equal(boardBatch("/somewhere/board"), null);
});

test("rows closed between published boards are credited to the lanes landed in between, and kept after a board is gone", () => {
	const root = fs.mkdtempSync(path.join(os.tmpdir(), "lane-ledger-"));
	try {
		const results = path.join(root, "results"), home = path.join(root, "train");
		fs.mkdirSync(results);
		fs.mkdirSync(path.join(home, "results"), { recursive: true });
		const row = (name, status) => ({ name, context: "server", status, tags: [], max: { position: 1 } });
		const boards = [
			["20261207-100000", "aaaaaaaaaa", Date.parse("2026-12-07T09:00:00Z"), [row("a", "diverged"), row("b", "diverged"), row("c", "exact")]],
			["20261207-110000", "bbbbbbbbbb", Date.parse("2026-12-07T10:00:00Z"), [row("a", "exact"), row("b", "diverged"), row("c", "exact")]],
			["20261207-120000", "cccccccccc", Date.parse("2026-12-07T11:00:00Z"), [row("a", "exact"), row("b", "within-spread"), row("c", "diverged"), row("d", "exact")]],
			["20261208-010000", "dddddddddd", Date.parse("2026-12-08T00:30:00Z"), [row("a", "exact"), row("b", "within-spread"), row("c", "exact"), row("d", "exact")]],
		];
		for (const [batch, sha, pushedAt, rows] of boards) {
			const dir = path.join(home, "batches", batch);
			fs.mkdirSync(path.join(dir, "t1", "physics-candidate", "nextgen"), { recursive: true });
			fs.writeFileSync(path.join(dir, "batch.json"), JSON.stringify({ batch, pushedAt }));
			const board = path.join(dir, "t1", "physics-candidate", "nextgen", "scoreboard.json");
			fs.writeFileSync(board, JSON.stringify({ solver: "nextgen", rows }));
			fs.writeFileSync(path.join(results, `clusters-${sha}.json`), JSON.stringify({ board, metrics: {} }, null, 1));
		}
		const entry = (id, batch, summary, state = "landed") => fs.writeFileSync(path.join(home, "results", `${id}.json`), JSON.stringify({ id, batch, summary, state, main: boards.find(b => b[0] === batch)?.[1] }));
		entry("20261207-105900-11111111", "20261207-110000", "FLOAT-O L1: one");
		entry("20261207-115900-22222222", "20261207-120000", "L3: two");
		entry("20261207-115901-33333333", "20261207-120000", "FLOAT-O: three");
		entry("20261207-115902-44444444", "20261207-120000", "L9: ejected", "ejected");

		const windows = ledger(results, home);
		assert.deepEqual(windows.map(w => [w.to, w.lane, w.closed.map(c => c.name), w.lost]), [
			["bbbbbbbbbb", "FLOAT-O", ["a"], []],
			["cccccccccc", "FLOAT-O + L3", ["b"], ["c"]],
			["dddddddddd", "no entry", ["c"], []],
		]);
		const md = ledgerMarkdown(windows, { start: { sha: "aaaaaaaaaa", exactOrWithin: 100 }, exactOrWithin: 4 });
		assert.match(md, /Running total: \*\*102\*\* = 100 \+ 3 closed − 1 lost; this board has 4/);
		assert.match(md, /\| 2026-12-07 \| FLOAT-O \| 1 \| 0 \| 1 \| 1 \|/);
		assert.match(md, /\| 2026-12-07 \| FLOAT-O \+ L3 \| 1 \| 1 \| 0 \| 1 \|/);
		assert.match(md, /\*\*2026-12-07\*\* \| \*\*all lanes\*\* \| \*\*2\*\* \| \*\*1\*\* \| \*\*1\*\* \| running total \*\*101\*\*/);
		assert.match(md, /\*\*2026-12-08\*\* \| \*\*all lanes\*\* \| \*\*1\*\* \| \*\*0\*\* \| \*\*1\*\* \| running total \*\*102\*\*/);
		assert.doesNotMatch(md, /aaaaaaaaaa \|/, "a board before the start is not listed");

		// The train deletes a batch: its windows keep their counts from lane-ledger.json.
		fs.rmSync(path.join(home, "batches", "20261207-110000", "t1"), { recursive: true });
		assert.deepEqual(ledger(results, home).map(w => w.closed?.length), [1, 1, 1]);
		fs.rmSync(path.join(results, "lane-ledger.json"));
		assert.deepEqual(ledger(results, home, { write: false }).map(w => w.closed?.length ?? null), [null, null, 1]);
		assert.match(ledgerMarkdown(ledger(results, home, { write: false }), { start: { sha: "aaaaaaaaaa", exactOrWithin: 100 } }), /2 window\(s\) whose boards were gone/);
	} finally {
		fs.rmSync(root, { recursive: true, force: true });
	}
});

// A results folder and train home with one published board per [batch, sha, pushedAt (or null), rows].
function fixture(boards) {
	const root = fs.mkdtempSync(path.join(os.tmpdir(), "lane-ledger-"));
	const results = path.join(root, "results"), home = path.join(root, "train");
	fs.mkdirSync(results);
	fs.mkdirSync(path.join(home, "results"), { recursive: true });
	for (const [batch, sha, pushedAt, rows] of boards) {
		const dir = path.join(home, "batches", batch);
		fs.mkdirSync(path.join(dir, "t1", "physics-candidate", "nextgen"), { recursive: true });
		if (pushedAt != null) fs.writeFileSync(path.join(dir, "batch.json"), JSON.stringify({ batch, pushedAt }));
		const board = path.join(dir, "t1", "physics-candidate", "nextgen", "scoreboard.json");
		fs.writeFileSync(board, JSON.stringify({ solver: "nextgen", rows }));
		fs.writeFileSync(path.join(results, `clusters-${sha}.json`), JSON.stringify({ board, metrics: {} }, null, 1));
	}
	const entry = (id, batch, summary, extra = {}) =>
		fs.writeFileSync(path.join(home, "results", `${id}.json`), JSON.stringify({ id, batch, summary, state: "landed", main: boards.find(b => b[0] === batch)?.[1], ...extra }));
	return { root, results, home, entry, done: () => fs.rmSync(root, { recursive: true, force: true }) };
}
const row = (name, status) => ({ name, context: "server", status, tags: [], max: { position: 1 } });

test("the running total starts at main 03376f981d's board with 185 rows", () => {
	assert.deepEqual(START, { sha: "03376f981d", exactOrWithin: 185 });
	const f = fixture([
		["20261207-090000", "1111111111", Date.parse("2026-12-07T08:00:00Z"), [row("a", "diverged"), row("b", "diverged")]],
		["20261207-100000", "03376f981d", Date.parse("2026-12-07T09:00:00Z"), [row("a", "exact"), row("b", "diverged")]],
		["20261207-110000", "2222222222", Date.parse("2026-12-07T10:00:00Z"), [row("a", "exact"), row("b", "exact")]],
	]);
	try {
		const md = ledgerMarkdown(ledger(f.results, f.home), { exactOrWithin: 187 });
		assert.match(md, /Since the board of main 03376f981d \(verified 2026-12-07 09:00Z\), with 185 exact/);
		assert.match(md, /Running total: \*\*186\*\* = 185 \+ 1 closed − 0 lost/, "the window into the start board is not counted");
		assert.doesNotMatch(md, /\| 03376f981d \|/);
		assert.match(ledgerMarkdown(ledger(f.results, f.home), { start: { sha: "ffffffffff", exactOrWithin: 1 } }), /start board ffffffffff is not among the boards published here/);
	} finally {
		f.done();
	}
});

test("a board's time is the train's verify record, else its push, else when the ledger first saw it, never the file's", () => {
	const f = fixture([
		["20261207-100000", "aaaaaaaaaa", Date.parse("2026-12-07T09:00:00Z"), [row("a", "diverged")]],
		["20261207-110000", "bbbbbbbbbb", Date.parse("2026-12-07T10:00:00Z"), [row("a", "exact")]],
		["20261207-120000", "cccccccccc", null, [row("a", "exact")]],
	]);
	try {
		fs.writeFileSync(path.join(f.home, "events.jsonl"), [
			{ at: "2026-12-07T10:05:00.000Z", kind: "landed", sha: "bbbbbbbbbb00" },
			"not json",
			{ at: "2026-12-07T10:07:00.000Z", kind: "verified", sha: "bbbbbbbbbb0123456789" },
			{ at: "2026-12-07T10:09:00.000Z", kind: "verified", sha: "bbbbbbbbbb0123456789" },
		].map(e => (typeof e === "string" ? e : JSON.stringify(e))).join("\n") + "\n");
		const seen = Date.parse("2026-12-07T13:00:00Z");
		const first = ledger(f.results, f.home, { now: seen });
		assert.deepEqual(first.map(w => new Date(w.at).toISOString()), ["2026-12-07T10:07:00.000Z", "2026-12-07T13:00:00.000Z"]);
		// The train rewrites a board file and the verify record is tidied away: the stored times stay.
		const file = path.join(f.results, "clusters-cccccccccc.json");
		fs.writeFileSync(file, fs.readFileSync(file));
		fs.rmSync(path.join(f.home, "events.jsonl"));
		const again = ledger(f.results, f.home, { now: seen + 3_600_000 });
		assert.equal(new Date(again[1].at).toISOString(), "2026-12-07T13:00:00.000Z");
		const stored = JSON.parse(fs.readFileSync(path.join(f.results, "lane-ledger.json"), "utf8"));
		assert.equal(stored.boards.bbbbbbbbbb.at, Date.parse("2026-12-07T10:07:00Z"));
		assert.equal(stored.boards.cccccccccc.batch, "20261207-120000");
	} finally {
		f.done();
	}
});

test("a revert is charged to the lane it reverts, not to the lanes landed beside it", () => {
	const f = fixture([
		["20261207-100000", "aaaaaaaaaa", Date.parse("2026-12-07T09:00:00Z"), [row("a", "diverged"), row("b", "exact"), row("c", "diverged")]],
		["20261207-110000", "bbbbbbbbbb", Date.parse("2026-12-07T10:00:00Z"), [row("a", "exact"), row("b", "diverged"), row("c", "diverged")]],
		["20261207-120000", "cccccccccc", Date.parse("2026-12-07T11:00:00Z"), [row("a", "diverged"), row("b", "exact"), row("c", "exact")]],
	]);
	try {
		f.entry("20261207-105900-11111111", "20261207-110000", "L2: closes a, loses b", { state: "reverted", at: "2026-12-07T10:30:00Z", revert: "9999999999aa" });
		f.entry("20261207-115900-22222222", "20261207-120000", "FLOAT-O: closes c");
		const windows = ledger(f.results, f.home);
		assert.deepEqual(windows.map(w => w.shares.map(c => [c.lane, c.revertOf ?? null, c.closed.map(r => r.name), c.lost])), [
			[["L2", null, ["a"], ["b"]]],
			[["L2", "20261207-105900-11111111", ["b"], ["a"]], ["FLOAT-O", null, ["c"], []]],
		]);
		assert.equal(windows[1].lane, "L2; FLOAT-O");
		assert.deepEqual(windows[1].reverts.map(e => e.id), ["20261207-105900-11111111"]);
		const md = ledgerMarkdown(windows, { start: { sha: "aaaaaaaaaa", exactOrWithin: 10 } });
		assert.match(md, /\| 2026-12-07 \| FLOAT-O \| 1 \| 0 \| 1 \| 1 \|/);
		assert.match(md, /\| 2026-12-07 \| L2 \| 2 \| 2 \| 0 \| 2 \|/);
		assert.match(md, /revert of 11111111 L2: closes a, loses b/);
		assert.match(md, /L2 \(revert of 11111111\): \+1 −1<br>FLOAT-O: \+1 −0/);

		// Landed and reverted between the same two boards: nothing to split.
		f.entry("20261207-105900-11111111", "20261207-110000", "L2: closes a, loses b", { state: "reverted", at: "2026-12-07T09:30:00Z" });
		assert.deepEqual(ledger(f.results, f.home).map(w => w.lane), ["L2", "FLOAT-O"]);
	} finally {
		f.done();
	}
});

test("runs at the same time keep each other's windows, a dead run's lock and temp files are cleared", () => {
	const root = fs.mkdtempSync(path.join(os.tmpdir(), "lane-ledger-"));
	try {
		const file = path.join(root, "lane-ledger.json");
		fs.writeFileSync(file, JSON.stringify({ boards: { aaaaaaaaaa: { at: 1, batch: "x" } }, windows: { "a..b": { closed: [], lost: ["q"] } } }));
		const old = new Date(Date.now() - 3_600_000);
		fs.writeFileSync(`${file}.lock`, "");
		fs.utimesSync(`${file}.lock`, old, old);
		fs.writeFileSync(`${file}.123.456.tmp`, "{");
		fs.utimesSync(`${file}.123.456.tmp`, old, old);
		fs.writeFileSync(`${file}.124.457.tmp`, "{");
		assert.equal(saveStore(root, { boards: { aaaaaaaaaa: { at: 2, batch: "x" }, bbbbbbbbbb: { at: 3, batch: "y" } }, windows: { "b..c": { closed: [], lost: [] } } }), true);
		const merged = JSON.parse(fs.readFileSync(file, "utf8"));
		assert.deepEqual(Object.keys(merged.windows).sort(), ["a..b", "b..c"]);
		assert.equal(merged.boards.aaaaaaaaaa.at, 1, "the time already stored wins");
		assert.equal(merged.boards.bbbbbbbbbb.at, 3);
		assert.deepEqual(fs.readdirSync(root).sort(), ["lane-ledger.json", "lane-ledger.json.124.457.tmp"], "a fresh temp file may be a live run's");

		fs.writeFileSync(`${file}.lock`, "");
		assert.equal(saveStore(root, { boards: {}, windows: {} }, { waitMs: 50 }), false, "a live lock is waited on, not taken");
		assert.ok(fs.existsSync(`${file}.lock`));
	} finally {
		fs.rmSync(root, { recursive: true, force: true });
	}
});

test("a one-word capitalised lane name is a lane", () => {
	assert.equal(laneOfSummary("MESH: casts against a mesh"), "MESH");
	assert.equal(laneOfSummary("COLLIDE fixture: two boxes"), "COLLIDE");
	assert.equal(laneOfSummary("SLEEP follow-up: an island"), "SLEEP");
	assert.equal(laneOfSummary("NextGen solves a weld"), "other");
	assert.equal(laneOfSummary("A rig steps"), "other");
});

test("a verify run's board is ordered by when main became its sha, not by when the verify run started", () => {
	const f = fixture([
		["20261207-040000", "aaaaaaaaaa", Date.parse("2026-12-07T03:00:00Z"), [row("a", "diverged"), row("b", "diverged")]],
		["20261207-054645", "86466d5406", Date.parse("2026-12-07T05:04:00Z"), [row("a", "exact"), row("b", "exact")]],
	]);
	try {
		// main 03376f981d's board comes from its verify run, whose folder starts after the next batch's does
		const board = path.join(f.home, "verify", "20261207-054654-03376f981d", "nextgen", "scoreboard.json");
		fs.mkdirSync(path.dirname(board), { recursive: true });
		fs.writeFileSync(board, JSON.stringify({ solver: "nextgen", rows: [row("a", "exact"), row("b", "diverged")] }));
		fs.writeFileSync(path.join(f.results, "clusters-03376f981d.json"), JSON.stringify({ board, metrics: {} }, null, 1));
		f.entry("20261207-053000-aaaa0001", "20261207-053000", "L3: closes a", { main: "03376f981d5b57a0" });
		f.entry("20261207-054642-938a3829", "20261207-054645", "FRICTION-O: closes b");
		fs.writeFileSync(path.join(f.home, "events.jsonl"), [
			{ at: "2026-12-07T04:40:00.000Z", kind: "landed", id: "20261207-053000-aaaa0001" },
			{ at: "2026-12-07T05:01:09.892Z", kind: "verified", sha: "03376f981d5b57a0" },
			{ at: "2026-12-07T05:03:55.137Z", kind: "landed", id: "20261207-054642-938a3829" },
		].map(e => JSON.stringify(e)).join("\n") + "\n");
		const windows = ledger(f.results, f.home, { write: false });
		assert.deepEqual(windows.map(w => [w.from, w.to, w.lane, w.closed.map(r => r.name)]), [
			["aaaaaaaaaa", "03376f981d", "L3", ["a"]],
			["03376f981d", "86466d5406", "FRICTION-O", ["b"]],
		]);
	} finally {
		f.done();
	}
});

test("a window whose only credit is a revert is labelled with the reverted lane", () => {
	const f = fixture([
		["20261207-100000", "aaaaaaaaaa", Date.parse("2026-12-07T09:00:00Z"), [row("a", "diverged")]],
		["20261207-110000", "bbbbbbbbbb", Date.parse("2026-12-07T10:00:00Z"), [row("a", "exact")]],
		["20261207-120000", "cccccccccc", Date.parse("2026-12-07T11:00:00Z"), [row("a", "diverged")]],
	]);
	try {
		f.entry("20261207-105900-11111111", "20261207-110000", "L2: closes a", { state: "reverted", at: "2026-12-07T10:30:00Z", revert: "cccccccccc00" });
		const windows = ledger(f.results, f.home, { write: false });
		assert.deepEqual(windows.map(w => w.lane), ["L2", "L2"]);
		assert.deepEqual(windows[1].shares.map(c => [c.lane, c.revertOf ?? null, c.lost]), [["L2", "20261207-105900-11111111", ["a"]]]);
	} finally {
		f.done();
	}
});

test("a ledger file that cannot be replaced makes saveStore return false and leaves no lock", () => {
	const dir = fs.mkdtempSync(path.join(os.tmpdir(), "lane-ledger-"));
	try {
		fs.mkdirSync(path.join(dir, "lane-ledger.json")); // a folder: the rename onto it fails
		assert.equal(saveStore(dir, { boards: {}, windows: { "a..b": { closed: [], lost: [] } } }), false);
		assert.equal(fs.existsSync(path.join(dir, "lane-ledger.json.lock")), false);
	} finally {
		fs.rmSync(dir, { recursive: true, force: true });
	}
});

test("boards follow main's history when the checkout has it, though a revert is verified after a later landing", () => {
	// main: P, then X (L2), then R (the train's revert of X), then M2 (FLOAT-O). R is verified after M2 landed.
	const repo = fs.mkdtempSync(path.join(os.tmpdir(), "lane-ledger-git-"));
	const git = (...args) => execFileSync("git", ["-C", repo, "-c", "user.name=t", "-c", "user.email=t@t", ...args], { encoding: "utf8" }).trim();
	git("init", "-q");
	const sha = {};
	for (const name of ["p", "x", "r", "m2"]) {
		git("commit", "-q", "--allow-empty", "-m", name);
		sha[name] = git("rev-parse", "HEAD");
	}
	const ten = name => sha[name].slice(0, 10);
	const f = fixture([
		["20261207-090000", ten("p"), Date.parse("2026-12-07T09:00:00Z"), [row("a", "diverged"), row("b", "diverged")]],
		["20261207-100100", ten("m2"), null, [row("a", "exact"), row("b", "diverged")]],
	]);
	try {
		const board = path.join(f.home, "verify", "20261207-100500-r", "nextgen", "scoreboard.json");
		fs.mkdirSync(path.dirname(board), { recursive: true });
		fs.writeFileSync(board, JSON.stringify({ solver: "nextgen", rows: [row("a", "diverged"), row("b", "diverged")] }));
		fs.writeFileSync(path.join(f.results, `clusters-${ten("r")}.json`), JSON.stringify({ board, metrics: {} }, null, 1));
		f.entry("20261207-092000-11111111", "20261207-092000", "L2: closes b", { main: sha.x, state: "reverted", at: "2026-12-07T10:00:00Z", revert: sha.r });
		f.entry("20261207-100100-22222222", "20261207-100100", "FLOAT-O: closes a", { main: sha.m2 });
		fs.writeFileSync(path.join(f.home, "events.jsonl"), [
			{ at: "2026-12-07T09:30:00.000Z", kind: "landed", id: "20261207-092000-11111111" },
			{ at: "2026-12-07T10:05:00.000Z", kind: "landed", id: "20261207-100100-22222222" },
			{ at: "2026-12-07T10:14:00.000Z", kind: "verified", sha: sha.r },
			{ at: "2026-12-07T10:40:00.000Z", kind: "verified", sha: sha.m2 },
		].map(e => JSON.stringify(e)).join("\n") + "\n");
		const lanes = opts => ledger(f.results, f.home, { write: false, ...opts }).map(w => [w.to, w.lane, w.closed.map(r => r.name), w.lost.map(r => r.name)]);
		assert.deepEqual(lanes({ repo }), [
			[ten("r"), "L2", [], []],
			[ten("m2"), "FLOAT-O", ["a"], []],
		]);
		// Without that history the train's times order them, R after M2.
		assert.deepEqual(lanes({ repo: f.root }).map(w => w[0]), [ten("m2"), ten("r")]);
	} finally {
		f.done();
		fs.rmSync(repo, { recursive: true, force: true });
	}
});
