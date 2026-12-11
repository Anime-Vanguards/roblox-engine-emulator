// PLAN-SCALE section 6's headline metric: rows closed per lane per day.
//
// The merge train publishes a board (CLUSTERS.md and clusters-<sha10>.json) after every verified main. Between two
// published boards, the rows that turned exact or within-spread are closed and the rows that stopped being so are lost,
// counted only over rows on both boards (a new scene's rows are not "closed"). Each such window is credited to the
// entries the train landed in it: train results (<train home>/results/<id>.json, state "landed", or "reverted" for an
// entry that landed and was taken back later) whose batch is after the previous board's batch and at or before this
// board's. An entry's lane is the first lane-shaped word of its summary ("FLOAT-O L1: ..." -> FLOAT-O, "L6 CORE ..." ->
// L6, "L4-HUMANOID: ..." -> L4-HUMANOID). A window that landed entries of several lanes is credited to all of them
// together ("FLOAT-O + L2"): one board cannot tell which entry closed which row. Rows that change with no landed entry
// are credited to "no entry".
//
// A revert is charged to the lane it reverts. In the first window whose board was verified at or after the revert, the
// rows the reverted entry's own window closed and this one loses, and the rows it lost and this one closes again, go to
// that lane; the window's other rows go to the lanes landed in it as usual. An entry landed and reverted between the
// same two boards needs no split: its window's rows already net out.
//
// A board's time is when the train verified that main (<train home>/events.jsonl, kind "verified"), else its batch's
// pushedAt, else when this ledger first saw it. The first of these is kept per board in <results>/lane-ledger.json with
// every window's counts, so a board the train later deletes keeps its counts and time. Runs at the same time merge
// their windows into that file under a lock rather than overwrite each other's.
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

// Where the running total starts: the board of verified main 03376f981d (2026-12-07 05:01Z), 185 rows exact or
// within-spread (PLAN-SCALE §6).
export const START = { sha: "03376f981d", exactOrWithin: 185 };
const LEDGER = "lane-ledger.json";
const REPO = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..", "..");

// Main's first-parent line in `repo`, sha10 -> position (0 oldest), from the first of HEAD and origin/main that holds
// every sha in `shas`, else null. This is the order main took them, which the train's times cannot always give: a
// revert commit or a sealed bisect step is verified while a later batch can already land.
export function mainRanks(repo, shas) {
	if (!shas.length) return null;
	for (const ref of ["HEAD", "origin/main"]) {
		let out = "";
		try {
			out = execFileSync("git", ["-C", repo, "rev-list", "--first-parent", ref], { encoding: "utf8", stdio: ["ignore", "pipe", "ignore"], maxBuffer: 256 << 20 });
		} catch {
			continue;
		}
		const line = out.split("\n").filter(Boolean).reverse();
		const ranks = new Map(line.map((sha, i) => [sha.slice(0, 10), i]));
		if (shas.every(sha => ranks.has(sha))) return ranks;
	}
	return null;
}

export function laneOfSummary(summary) {
	const word = String(summary ?? "").trim().match(/^[^\s:]+/)?.[0] ?? "";
	return /^(L\d+(-[A-Z0-9]+)*|[A-Z][A-Z0-9]*(-[A-Z0-9]+)+|[A-Z][A-Z0-9]{2,})$/.test(word) ? word : "other";
}

// The batch a board was scored in: <..>/batches/<batch>/<step>/physics-candidate or <..>/verify/<batch>-<sha>/<..>.
export function boardBatch(board) {
	const text = String(board);
	const batch = text.match(/^(.*[\\/]batches[\\/](\d{8}-\d{6}))[\\/]/);
	if (batch) return { id: batch[2], json: `${batch[1]}${path.sep}batch.json` };
	const verify = text.match(/[\\/]verify[\\/](\d{8}-\d{6})/);
	return verify ? { id: verify[1], json: null } : null;
}

function readJson(file) {
	try {
		return JSON.parse(fs.readFileSync(file, "utf8"));
	} catch {
		return null;
	}
}

// The first time the train's events.jsonl records each key of one kind of event: keyOf(event) -> key or null.
function firstEvents(trainHome, kind, keyOf) {
	const times = new Map();
	let text = "";
	try {
		text = fs.readFileSync(path.join(trainHome, "events.jsonl"), "utf8");
	} catch {
		return times;
	}
	for (const line of text.split("\n")) {
		if (!line.includes(`"${kind}"`)) continue;
		let event = null;
		try {
			event = JSON.parse(line);
		} catch {
			continue;
		}
		const at = Date.parse(event?.at);
		const key = event?.kind === kind && Number.isFinite(at) ? keyOf(event) : null;
		if (key !== null && !times.has(key)) times.set(key, at);
	}
	return times;
}

// When the train verified each main, by sha10.
export const verifiedTimes = trainHome => firstEvents(trainHome, "verified", e => (typeof e.sha === "string" ? e.sha.slice(0, 10) : null));

// When the train landed each entry, by id.
export const landedTimes = trainHome => firstEvents(trainHome, "landed", e => (typeof e.id === "string" ? e.id : null));

// Published boards in `dir`, oldest first: { sha, file, board, batch, at (ms) }. `at` is the train's verify time
// (`verified`, from verifiedTimes), else the batch's pushedAt, else the time `known` (lane-ledger.json's boards)
// recorded, else now. `order` is when main became the board's sha (`mains`: the last landing of an entry onto it),
// else `at`. Boards are sorted by it: a verify run's folder can start after the next batch's.
export function publishedBoards(dir, { verified = new Map(), mains = new Map(), known = {}, now = Date.now() } = {}) {
	let names = [];
	try {
		names = fs.readdirSync(dir).filter(n => /^clusters-[0-9a-f]{10}\.json$/.test(n));
	} catch {}
	const boards = [];
	for (const n of names) {
		const file = path.join(dir, n);
		// Only the head of the file: the board path is its first key, and the files are ~0.75 MB.
		let head = "";
		try {
			const fd = fs.openSync(file, "r"), buf = Buffer.alloc(4096);
			try {
				head = buf.subarray(0, fs.readSync(fd, buf, 0, buf.length, 0)).toString("utf8");
			} finally {
				fs.closeSync(fd);
			}
		} catch {
			continue;
		}
		const m = head.match(/"board":\s*("(?:[^"\\]|\\.)*")/);
		if (!m) continue;
		let board = null;
		try {
			board = JSON.parse(m[1]);
		} catch {
			continue;
		}
		const batch = boardBatch(board);
		if (!batch) continue;
		const sha = n.slice(9, 19);
		const pushedAt = batch.json ? readJson(batch.json)?.pushedAt : null;
		const at = verified.get(sha) ?? (Number.isFinite(pushedAt) ? pushedAt : null) ?? (Number.isFinite(known[sha]?.at) ? known[sha].at : now);
		boards.push({ sha, file, board, batch: batch.id, at, order: mains.get(sha) ?? at });
	}
	return boards.sort((a, b) => a.order - b.order || a.batch.localeCompare(b.batch));
}

// Landed train entries, oldest batch first: { id, summary, lane, batch, main (the sha10 it landed as), at (when it landed,
// ms, from events.jsonl, or null), reverted? }. An entry the train reverted after
// it landed keeps its batch; `reverted` is { at (ms or null), sha (the revert commit's sha10 or null) }.
export function landedEntries(trainHome) {
	const dir = path.join(trainHome, "results"), landed = landedTimes(trainHome);
	let names = [];
	try {
		names = fs.readdirSync(dir).filter(n => n.endsWith(".json"));
	} catch {}
	const entries = [];
	for (const n of names) {
		const r = readJson(path.join(dir, n));
		if ((r?.state !== "landed" && r?.state !== "reverted") || typeof r.batch !== "string") continue;
		const id = String(r.id ?? n.slice(0, -5));
		const entry = { id, summary: r.summary ?? "", lane: laneOfSummary(r.summary), batch: r.batch,
			main: typeof r.main === "string" ? r.main.slice(0, 10) : null, at: landed.get(id) ?? null };
		if (r.state === "reverted") {
			const at = Date.parse(r.at);
			entry.reverted = { at: Number.isFinite(at) ? at : null, sha: typeof r.revert === "string" ? r.revert.slice(0, 10) : null };
		}
		entries.push(entry);
	}
	return entries.sort((a, b) => a.batch.localeCompare(b.batch) || a.id.localeCompare(b.id));
}

// Closed and lost rows between two boards (both still on disk), or null. `boardMetrics` and `readBoard` are
// clusters.mjs's (passed in, so this module imports nothing from it and clusters.mjs can load it lazily).
function compare(previous, current, { boardMetrics, readBoard }) {
	try {
		const metrics = boardMetrics(readBoard(current.board).board.rows, readBoard(previous.board).board.rows);
		return { closed: metrics.closed.rows, lost: metrics.closed.lost };
	} catch {
		return null;
	}
}

const sleep = ms => Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms);

function removeQuietly(file) {
	try {
		fs.unlinkSync(file);
	} catch {}
}

// Writes `store` into <dir>/lane-ledger.json merged with what is there now, under <file>.lock, so two runs at once
// keep each other's windows; what is already on disk wins (a board's first-seen time, a window's first count). A lock
// older than a minute is a dead run's and is taken over; temp files a dead run left are removed. Returns false when
// the lock stayed busy or the write failed (the windows are counted again next run).
export function saveStore(dir, store, { waitMs = 10_000 } = {}) {
	try {
		return saveLocked(dir, store, waitMs);
	} catch {
		return false; // a ledger another program holds open (EPERM on Windows), a full disk
	}
}

// A lock older than a minute is a dead run's. It is moved aside before it is removed, so of two runs that find it dead
// only one removes it, and one that finds the moved lock fresh (a live run took it in between) puts it back.
function takeOverDead(lock) {
	try {
		if (Date.now() - fs.statSync(lock).mtimeMs <= 60_000) return;
		const moved = `${lock}.${process.pid}.${Date.now()}.dead`;
		fs.renameSync(lock, moved);
		if (Date.now() - fs.statSync(moved).mtimeMs <= 60_000) {
			try {
				fs.linkSync(moved, lock);
			} catch {}
		}
		removeQuietly(moved);
	} catch {}
}

function saveLocked(dir, store, waitMs) {
	const file = path.join(dir, LEDGER), lock = `${file}.lock`;
	let fd = null;
	for (const until = Date.now() + waitMs; fd === null;) {
		try {
			fd = fs.openSync(lock, "wx");
		} catch (e) {
			if (e.code !== "EEXIST") throw e;
			takeOverDead(lock);
			if (Date.now() >= until) return false;
			sleep(25);
		}
	}
	const tmp = `${file}.${process.pid}.${Date.now()}.tmp`;
	try {
		const disk = readJson(file);
		const merged = {
			boards: { ...store.boards, ...disk?.boards },
			windows: { ...store.windows, ...disk?.windows },
		};
		fs.writeFileSync(tmp, JSON.stringify(merged, null, 1));
		fs.renameSync(tmp, file);
		return true;
	} finally {
		removeQuietly(tmp);
		try {
			fs.closeSync(fd);
		} catch {}
		removeQuietly(lock);
		let names = [];
		try {
			names = fs.readdirSync(dir).filter(n => n.startsWith(`${LEDGER}.`) && (n.endsWith(".tmp") || n.endsWith(".dead")));
		} catch {}
		for (const n of names) {
			try {
				if (Date.now() - fs.statSync(path.join(dir, n)).mtimeMs > 10 * 60_000) removeQuietly(path.join(dir, n));
			} catch {}
		}
	}
}

const nameOf = row => (typeof row === "string" ? row : row?.name);

// Splits a window's rows between the reverts charged to it and the lanes landed in it (`lane`). `reverts` are
// [{ entry, rows }]: the reverted entry and its own window's rows.
function laneShares(rows, lane, reverts) {
	let closed = rows.closed, lost = rows.lost;
	const out = [];
	for (const { entry, rows: landed } of reverts) {
		const reClosed = new Set(landed.lost.map(nameOf)), reLost = new Set(landed.closed.map(nameOf));
		const back = { lane: entry.lane, revertOf: entry.id, closed: closed.filter(r => reClosed.has(nameOf(r))), lost: lost.filter(r => reLost.has(nameOf(r))) };
		closed = closed.filter(r => !reClosed.has(nameOf(r)));
		lost = lost.filter(r => !reLost.has(nameOf(r)));
		out.push(back);
	}
	if (!out.length || closed.length || lost.length || lane !== "no entry") out.push({ lane, closed, lost });
	return out;
}

// Every window between consecutive published boards in `dir`, credited to the entries landed in it and the reverts
// charged to it. Windows computed once are read back from lane-ledger.json; `write` stores the new ones there. `board`
// is { boardMetrics, readBoard } from clusters.mjs.
export function ledger(dir, trainHome, board, { write = true, now = Date.now(), repo = REPO } = {}) {
	const read = readJson(path.join(dir, LEDGER));
	const store = { boards: { ...read?.boards }, windows: { ...read?.windows } };
	const entries = landedEntries(trainHome);
	// When main became each sha: the last landing onto it (a batch's entries land together).
	const mains = new Map();
	for (const e of entries) if (e.main && e.at !== null) mains.set(e.main, Math.max(mains.get(e.main) ?? -Infinity, e.at));
	const boards = publishedBoards(dir, { verified: verifiedTimes(trainHome), mains, known: store.boards, now });
	// An entry with no landing record landed when its main's board did, else when its batch pushed.
	for (const e of entries) {
		if (e.at !== null) continue;
		const pushedAt = readJson(path.join(trainHome, "batches", e.batch, "batch.json"))?.pushedAt;
		e.at = (e.main ? boards.find(b => b.sha === e.main)?.order : null) ?? (Number.isFinite(pushedAt) ? pushedAt : null);
	}
	// Where each board and entry sits on main: its position on main's first-parent line when this checkout has every
	// board's sha, else the train's times.
	const ranks = mainRanks(repo, boards.map(b => b.sha));
	if (ranks) boards.sort((a, b) => ranks.get(a.sha) - ranks.get(b.sha));
	const place = ranks ? (e => (e.main && ranks.has(e.main) ? ranks.get(e.main) : null)) : (e => e.at);
	const bound = ranks ? (b => ranks.get(b.sha)) : (b => b.order);
	let changed = false;
	for (const b of boards) {
		if (Number.isFinite(store.boards[b.sha]?.at)) continue;
		store.boards[b.sha] = { at: b.at, batch: b.batch };
		changed = true;
	}
	const windows = [];
	for (let i = 1; i < boards.length; i++) {
		const previous = boards[i - 1], current = boards[i];
		const key = `${previous.sha}..${current.sha}`;
		let rows = store.windows[key];
		if (!rows) {
			rows = compare(previous, current, board);
			if (rows) {
				store.windows[key] = rows;
				changed = true;
			}
		}
		const landed = entries.filter(e => place(e) !== null && place(e) > bound(previous) && place(e) <= bound(current));
		const lanes = [...new Set(landed.map(e => e.lane))].sort();
		windows.push({
			from: previous.sha, fromAt: previous.at, to: current.sha, batch: current.batch, at: current.at, bound: bound(current), entries: landed, reverts: [],
			lane: lanes.length ? lanes.join(" + ") : "no entry", rows: rows ?? null,
		});
	}
	// Each revert goes to the first window whose board is the revert commit or was verified at or after it, when that is
	// a later window than the one the entry landed in.
	for (const entry of entries) {
		if (!entry.reverted) continue;
		const own = windows.findIndex(w => w.entries.includes(entry));
		if (own < 0 || !windows[own].rows) continue;
		const revertedAt = ranks ? (entry.reverted.sha ? ranks.get(entry.reverted.sha) : null) ?? null : entry.reverted.at;
		const at = windows.findIndex((w, i) => i >= own && ((entry.reverted.sha && w.to === entry.reverted.sha) || (revertedAt != null && w.bound >= revertedAt)));
		if (at > own) windows[at].reverts.push({ entry, rows: windows[own].rows });
	}
	for (const w of windows) {
		const split = w.rows ? laneShares(w.rows, w.lane, w.reverts) : null;
		w.shares = split;
		w.closed = w.rows ? w.rows.closed : null;
		w.lost = w.rows ? w.rows.lost : null;
		if (split && (split.length > 1 || split.some(c => c.revertOf))) w.lane = split.map(c => c.lane).join("; ");
		w.reverts = w.reverts.map(r => r.entry);
		delete w.rows;
		delete w.bound;
	}
	if (write && changed) saveStore(dir, store);
	return windows;
}

const day = ms => new Date(ms).toISOString().slice(0, 10);
const hm = ms => new Date(ms).toISOString().slice(11, 16);
const cell = s => String(s).replace(/\\/g, "\\\\").replace(/\|/g, "\\|");
const short = (s, n = 70) => (s.length > n ? s.slice(0, n - 1) + "…" : s);
const creditLabel = c => (c.revertOf ? `${c.lane} (revert of ${c.revertOf.slice(-8)})` : c.lane);

// The section for CLUSTERS.md. `exactOrWithin` is the board's current count. Windows are counted from the one that
// starts at the start board.
export function ledgerMarkdown(windows, { start = START, exactOrWithin = null } = {}) {
	const first = windows.findIndex(w => w.from === start.sha);
	const counted = first >= 0 ? windows.slice(first) : [];
	const since = first >= 0 ? `${day(windows[first].fromAt)} ${hm(windows[first].fromAt)}Z` : null;
	const lines = [`## Rows closed per lane (PLAN-SCALE §6)`, ""];
	lines.push(`Since the board of main ${start.sha}${since ? ` (verified ${since})` : ""}, with ${start.exactOrWithin} exact plus within-spread rows. A row is closed when it turns exact or within-spread between two published boards and lost when it stops being so; rows new to a board are not counted. Each board-to-board window is credited to the lanes of the entries the train landed in it (the first word of each summary); a window with entries of several lanes is credited to them together. A revert is charged to the lane it reverts.`, "");
	if (!counted.length) {
		const last = windows.length ? windows[windows.length - 1].to : null;
		lines.push(first < 0 && last !== start.sha ? `The start board ${start.sha} is not among the boards published here.` : "No published board since then.", "");
		return lines.join("\n") + "\n";
	}
	const known = counted.filter(w => w.shares);
	const net = known.reduce((n, w) => n + w.closed.length - w.lost.length, 0);
	const unknown = counted.length - known.length;
	lines.push(`- Running total: **${start.exactOrWithin + net}** = ${start.exactOrWithin} + ${known.reduce((n, w) => n + w.closed.length, 0)} closed − ${known.reduce((n, w) => n + w.lost.length, 0)} lost${unknown ? ` (${unknown} window(s) whose boards were gone before they were counted)` : ""}${exactOrWithin != null ? `; this board has ${exactOrWithin} exact plus within-spread (the difference is rows new to the board or gone from it)` : ""}.`, "");

	const byDay = new Map();
	for (const w of known) {
		const d = day(w.at), lanes = byDay.get(d) ?? byDay.set(d, new Map()).get(d);
		for (const c of w.shares) {
			const t = lanes.get(c.lane) ?? lanes.set(c.lane, { closed: 0, lost: 0, windows: new Set() }).get(c.lane);
			t.closed += c.closed.length;
			t.lost += c.lost.length;
			t.windows.add(w.to);
		}
	}
	lines.push("| Day (UTC) | Lane | Closed | Lost | Net | Boards |", "|---|---|---:|---:|---:|---:|");
	let running = start.exactOrWithin;
	for (const [d, lanes] of byDay) {
		const rows = [...lanes].sort((a, b) => (b[1].closed - b[1].lost) - (a[1].closed - a[1].lost) || a[0].localeCompare(b[0]));
		for (const [lane, t] of rows) lines.push(`| ${d} | ${cell(lane)} | ${t.closed} | ${t.lost} | ${t.closed - t.lost} | ${t.windows.size} |`);
		const closed = rows.reduce((n, [, t]) => n + t.closed, 0), lost = rows.reduce((n, [, t]) => n + t.lost, 0);
		running += closed - lost;
		lines.push(`| **${d}** | **all lanes** | **${closed}** | **${lost}** | **${closed - lost}** | running total **${running}** |`);
	}

	lines.push("", "| Board (UTC) | Main | Landed entries | Credited to | Closed | Lost |", "|---|---|---|---|---:|---:|");
	for (const w of counted.slice().reverse()) {
		const landed = [
			...w.entries.map(e => `${e.id.slice(-8)} ${short(e.summary)}`),
			...w.reverts.map(e => `revert of ${e.id.slice(-8)} ${short(e.summary)}`),
		];
		const credited = w.shares && w.shares.length > 1
			? w.shares.map(c => `${creditLabel(c)}: +${c.closed.length} −${c.lost.length}`).join("<br>")
			: w.lane;
		const closed = w.closed ? w.closed.length : "board gone", lost = w.lost ? w.lost.length : "-";
		const names = w.closed?.length ? ` (${w.closed.slice(0, 3).map(nameOf).join(", ")}${w.closed.length > 3 ? ", …" : ""})` : "";
		const lostNames = w.lost?.length ? ` (${w.lost.slice(0, 3).map(nameOf).join(", ")}${w.lost.length > 3 ? ", …" : ""})` : "";
		lines.push(`| ${day(w.at)} ${hm(w.at)} | ${w.to} | ${cell(landed.length ? landed.join("<br>") : "-")} | ${cell(credited)} | ${closed}${cell(names)} | ${lost}${cell(lostNames)} |`);
	}
	return lines.join("\n") + "\n\n";
}

// Where the train keeps its results: --train, AV_MERGE_TRAIN_HOME, or ../../merge-train/r-engine from the published results
// folder.
export function trainHome(resultsDir, explicit = null, env = process.env) {
	if (explicit) return explicit;
	if (env.AV_MERGE_TRAIN_HOME) return env.AV_MERGE_TRAIN_HOME;
	return path.resolve(resultsDir, "..", "..", "merge-train", "r-engine");
}
