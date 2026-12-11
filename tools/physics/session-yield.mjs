// A physics board starts no r-engine work while an exclusive sim/Studio session (session-queue.mjs `run --exclusive`, a
// timing measurement) runs or is next in the queue: full boards keep the CPU busy for about an hour, and a measurement
// taken beside one is wrong. The board prints one line when it starts waiting and one when it goes on. Work already
// running finishes; rows from the score cache need no r-engine and go on while the board waits.
//
// Not waiting:
// - --ignore-exclusive, or AV_BOARD_YIELD=0 (kill switch);
// - inside a session-queue session (AV_SESSION_LEASE_<KIND> came down the environment): the session waits for its own
//   board, and an exclusive session queued behind it waits for it to end;
// - merge-train and gate runs, --ci, runs cargo started (tests/physics.rs in the train's land) and CI: an exclusive
//   session waits for train work and builds, so such a board waiting for it would never go on (the train holds its next
//   batch for exclusive sessions instead: session-queue.mjs train-hold);
// - under `node --test` (NODE_TEST_CONTEXT): a test's board is a few scenes, and a test can strip the train's
//   variables to isolate its board (test.mjs's score-cache board did, and held a train batch 1.5 h behind an
//   exclusive session that was waiting for that batch);
// - when no session-queue.mjs is found (R_ENGINE_PHYSICS_QUEUE, else .tools/*/tools/session-queue.mjs above this folder).
// A status that cannot be read counts as no exclusive session, so a broken queue never stops boards.
import fs from "node:fs";
import path from "node:path";
import { execFile } from "node:child_process";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const REFRESH_MS = 10_000;

export function sessionQueuePath(env = process.env) {
	if (env.R_ENGINE_PHYSICS_QUEUE) return env.R_ENGINE_PHYSICS_QUEUE;
	for (let dir = here; ; dir = path.dirname(dir)) {
		const folder = path.join(dir, ".tools");
		if (fs.existsSync(folder)) {
			for (const name of fs.readdirSync(folder)) {
				const file = path.join(folder, name, "tools", "session-queue.mjs");
				if (fs.existsSync(file)) return file;
			}
		}
		if (dir === path.dirname(dir)) return null;
	}
}

// Why this run does not wait for exclusive sessions, or null when it does.
export function yieldOff(opts = {}, env = process.env) {
	if (opts["ignore-exclusive"]) return "--ignore-exclusive";
	if (env.AV_BOARD_YIELD === "0") return "AV_BOARD_YIELD=0";
	if (env.NODE_TEST_CONTEXT) return "under node --test";
	if (Object.keys(env).some(k => k.startsWith("AV_SESSION_LEASE_") && env[k])) return "inside a session-queue session";
	if (env.AV_MERGETRAIN === "1" || env.GATE_WT || env.GATE_OUT || env.GATE_PHYSICS_WT) return "merge train or gate";
	if (opts.ci) return "--ci";
	if (env.CARGO_MANIFEST_DIR || env.CARGO) return "started by cargo";
	if (env.CI || env.GITHUB_ACTIONS) return "CI";
	return null;
}

// The exclusive session a board waits for in a `session-queue.mjs status --json` reading: a holder that names the timing
// it holds the machine for, else such a session next in its queue: first, or behind only shared sessions while the first
// of them waits for free RAM (session-queue.mjs lets it go first then, and it starts draining). Null when there is none.
export function exclusiveSession(status) {
	const kinds = Object.entries(status?.kinds ?? {});
	for (const [kind, entry] of kinds) {
		if (entry?.holder?.exclusive) return { kind, who: entry.holder.who, reason: entry.holder.exclusive, state: "running" };
	}
	for (const [kind, entry] of kinds) {
		const queue = entry?.queue ?? [];
		const at = queue.findIndex(t => t?.exclusive);
		if (at < 0) continue;
		if (at === 0 || (queue[0].waiting === "ram" && queue.slice(0, at).every(t => t.shared === true)))
			return { kind, who: queue[at].who, reason: queue[at].exclusive, state: "next in the queue" };
	}
	return null;
}

function readStatus(queue) {
	return new Promise(resolve => {
		execFile(process.execPath, [queue, "status", "--json"], { encoding: "utf8", windowsHide: true, timeout: 20_000, maxBuffer: 16 << 20 }, (error, stdout) => {
			if (error) return resolve(null);
			try { resolve(JSON.parse(stdout)); } catch { resolve(null); }
		});
	});
}

const minutes = ms => (ms < 90_000 ? `${Math.round(ms / 1000)} s` : `${Math.round(ms / 60_000)} min`);

// The board's gate. held() answers at once from the last reading (refreshed in the background every 10 s while asked);
// wait() resolves once no exclusive session is running or next. Null when the run does not wait (yieldOff()).
export function sessionYield(opts = {}, { env = process.env, read = null, log = line => console.log(line), now = Date.now, refreshMs = REFRESH_MS } = {}) {
	if (yieldOff(opts, env)) return null;
	const queue = read ? null : sessionQueuePath(env);
	if (!read && !queue) return null;
	const readNow = read ?? (() => readStatus(queue));
	let session = null, readAt = -Infinity, reading = null, since = null;
	const note = found => {
		if (found && !session) {
			since = now();
			log(`Board waits: exclusive ${found.kind} session ${found.who ?? "?"} (${found.reason}) is ${found.state}; r-engine work goes on when it ends (--ignore-exclusive runs anyway).`);
		} else if (!found && session) {
			log(`Board goes on: the exclusive session ended after ${minutes(now() - since)} of waiting.`);
		}
		session = found;
	};
	const refresh = () => {
		reading ??= new Promise(resolve => resolve(readNow())).then(status => {
			readAt = now();
			note(status ? exclusiveSession(status) : null);
		}, () => { readAt = now(); note(null); }).finally(() => { reading = null; });
		return reading;
	};
	return {
		held() {
			if (now() - readAt >= refreshMs) refresh();
			return Boolean(session);
		},
		async wait() {
			await refresh();
			while (session) {
				await new Promise(r => setTimeout(r, refreshMs));
				await refresh();
			}
		},
		refresh,
	};
}
