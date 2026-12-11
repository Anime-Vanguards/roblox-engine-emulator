// How many r-engine workers a physics board runs at once, shared fairly by every board on the machine, and the queue that
// feeds them.
//
// Each board registers its process in a small ledger (%LOCALAPPDATA%\av-board-pool\slots.json, or
// ~/.cache/av-board-pool elsewhere; AV_BOARD_POOL_DIR overrides) and atomically leases workers under a machine-wide budget
//   B = max(2, min(24, floor((free RAM MB - 5120) / 250), logical CPUs - 8))
// divided fairly among the boards registered (boards whose process has ended are dropped from the ledger). Every worker
// launch claims its slot under the ledger lock so the sum across all boards never exceeds B; releasing updates the
// ledger at once so other boards take freed slots immediately. Before, each board ran four phase groups of eight
// workers at once (32 r-engine threads per board, 96 for three boards).
//
// The queue runs jobs heaviest first across every scene of the board, so a heavy scene starts at once and light ones
// fill the workers around it, with no chunk waiting on another's slowest scene. A job runs alone or with other queued
// jobs that need exactly the same environment, one worker per r-engine process; r-engine's results are the same either way.
//
// Kill switch: AV_BOARD_POOL=0 (AV_BOARD_FAST=0 turns it off with the other board speedups): the board runs its phase
// groups and workers as before.
import fs from "node:fs";
import os from "node:os";
import path from "node:path";

export function poolOff(env = process.env) {
	if (env.AV_BOARD_FAST === "0") return "AV_BOARD_FAST=0";
	if (env.AV_BOARD_POOL === "0") return "AV_BOARD_POOL=0";
	return null;
}

export function ledgerDirectory(env = process.env) {
	if (env.AV_BOARD_POOL_DIR) return env.AV_BOARD_POOL_DIR;
	if (process.platform === "win32" && env.LOCALAPPDATA) return path.join(env.LOCALAPPDATA, "av-board-pool");
	return path.join(os.homedir(), ".cache", "av-board-pool");
}

// The machine-wide worker budget for a free-memory reading (MB) and a logical CPU count. When the process is pinned
// to fewer logical CPUs than the machine has (e.g. a background affinity mask), the other CPUs are already reserved so
// subtracting 8 again would starve the pool down to 2 workers.
export function machineBudget(freeMB = os.freemem() / 1048576, cpus = null, totalCpus = null) {
	const avail = cpus ?? os.availableParallelism();
	const total = totalCpus ?? (cpus == null ? os.cpus().length : avail);
	const cpuCap = avail < total ? avail : avail - 8;
	return Math.max(2, Math.min(24, Math.floor((freeMB - 5120) / 250), cpuCap));
}

const alive = pid => {
	if (pid === process.pid) return true;
	try { process.kill(pid, 0); return true; } catch (error) { return error.code === "EPERM"; }
};

const waitArray = new Int32Array(new SharedArrayBuffer(4));
const sleepSync = ms => { Atomics.wait(waitArray, 0, 0, Math.max(1, ms)); };
const transientFs = error => error && (error.code === "EPERM" || error.code === "EACCES" || error.code === "EBUSY");

function readLedgerFile(file) {
	for (let attempt = 0; attempt < 15; attempt++) {
		try {
			const parsed = JSON.parse(fs.readFileSync(file, "utf8"));
			return parsed && typeof parsed.boards === "object" && parsed.boards !== null ? parsed : { boards: {} };
		} catch (error) {
			if (error.code === "ENOENT") return { boards: {} };
			if (error instanceof SyntaxError && attempt >= 1) return { boards: {} };
			if (transientFs(error) || error instanceof SyntaxError) { sleepSync(5 + Math.random() * 15); continue; }
			throw error;
		}
	}
	throw new Error("the board pool's ledger could not be read");
}

function writeLedgerFile(file, ledger) {
	const temp = file + "." + process.pid + ".tmp";
	const payload = JSON.stringify(ledger);
	try {
		fs.writeFileSync(temp, payload);
		for (let attempt = 0; attempt < 15; attempt++) {
			try { fs.renameSync(temp, file); return; }
			catch (error) {
				if (transientFs(error) && attempt < 14) { sleepSync(5 + Math.random() * 15); continue; }
				throw error;
			}
		}
	} finally {
		try { if (fs.existsSync(temp)) fs.rmSync(temp, { force: true }); } catch {}
	}
}

// The ledger, read and changed under a lock file (a lock older than 10 s is a crashed writer's and is taken over).
function withLedger(dir, change) {
	fs.mkdirSync(dir, { recursive: true });
	const file = path.join(dir, "slots.json"), lock = path.join(dir, "slots.lock");
	const deadline = Date.now() + 5000;
	for (;;) {
		try { fs.closeSync(fs.openSync(lock, "wx")); break; }
		catch (error) {
			if (error.code !== "EEXIST" && !transientFs(error)) throw error;
			if (error.code === "EEXIST") {
				try { if (Date.now() - fs.statSync(lock).mtimeMs > 10_000) { fs.rmSync(lock, { force: true }); continue; } } catch {}
			}
			if (Date.now() > deadline) throw new Error("the board pool's ledger stayed locked");
			sleepSync(5 + Math.random() * 20);
		}
	}
	try {
		const ledger = readLedgerFile(file);
		for (const pid of Object.keys(ledger.boards)) if (!alive(Number(pid))) delete ledger.boards[pid];
		const result = change(ledger);
		writeLedgerFile(file, ledger);
		return result;
	} finally { try { fs.rmSync(lock, { force: true }); } catch {} }
}

// Max-min fair cap for this board: boards that need fewer than an even share (e.g. tailing on one heavy scene) leave
// their unused budget to the others, while newly started boards (< 5 s old) always keep a full even share reserved.
function fairCapFor(ledger, totalBudget, me, myNeed, away, now) {
	const needs = [];
	for (const [pid, b] of Object.entries(ledger.boards)) {
		if (pid === me) needs.push(Math.max(1, myNeed));
		else if (now - (b.started ?? 0) < 5000 || !Number.isFinite(b.want)) needs.push(totalBudget);
		else needs.push(Math.max(Number(b.running) || 0, Number(b.want) || 0));
	}
	if (away || !Object.hasOwn(ledger.boards, me)) needs.push(Math.max(1, myNeed));
	let rem = totalBudget, left = needs.length, cap = totalBudget;
	for (const need of needs.sort((a, b) => a - b)) {
		const even = Math.floor(rem / left);
		if (need <= even) { rem -= need; left--; }
		else { cap = even; break; }
	}
	return Math.max(1, cap);
}

// This process's place in the ledger. share() is its current worker share (at least 1); claim()/release() atomically
// lease and return slots in slots.json so the total across every board never exceeds the machine budget.
export function joinPool({ env = process.env, budget = machineBudget, label = "" } = {}) {
	const dir = ledgerDirectory(env);
	const fixed = Number(env.AV_BOARD_WORKERS);
	const me = String(process.pid);
	let boards = 1, othersRunning = 0, ownRunning = 0, readAt = 0, joined = false, away = false, load = () => 0;
	const joinedAt = Date.now();
	const read = () => {
		try {
			withLedger(dir, ledger => {
				const running = Math.max(ownRunning, load());
				// (a board that left counts the others and takes one share among them, without its place in the ledger)
				if (!away) {
					ledger.boards[me] ??= { started: joinedAt, label };
					ledger.boards[me].running = running;
					ledger.boards[me].updated = Date.now();
				}
				let others = 0;
				for (const [pid, b] of Object.entries(ledger.boards)) if (pid !== me) others += Number(b.running) || 0;
				othersRunning = others;
				boards = away ? Object.keys(ledger.boards).length + 1 : Math.max(1, Object.keys(ledger.boards).length);
			});
			if (!away) joined = true;
		} catch {
			// Fail conservatively on ledger contention: never assume we are alone on the machine.
			if (!joined) boards = Math.max(boards, 2);
		}
		readAt = Date.now();
	};
	read();
	return {
		dir,
		share() {
			if (Number.isInteger(fixed) && fixed > 0) return fixed;
			// (boards started together see each other within their first seconds: until then a board's share grows by
			// two workers a quarter second, and the ledger is read every half second)
			const age = Date.now() - joinedAt;
			if (Date.now() - readAt > (age < 5000 ? 500 : 2000)) read();
			const B = budget();
			const fair = Math.max(1, Math.floor(B / boards));
			const headroom = Math.max(ownRunning, B - othersRunning);
			return Math.max(1, Math.min(fair, headroom, 2 + 2 * Math.floor(age / 250)));
		},
		// Atomically claim up to maxThreads worker slots in the ledger, strictly bounded by B - othersRunning.
		claim(currentRunning, maxThreads = 1, queuedCount = 1) {
			if (Number.isInteger(fixed) && fixed > 0) {
				const grant = Math.max(0, Math.min(maxThreads, fixed - currentRunning));
				ownRunning = currentRunning + grant;
				return grant;
			}
			try {
				return withLedger(dir, ledger => {
					const now = Date.now();
					const B = budget();
					if (!away) ledger.boards[me] ??= { started: joinedAt, label };
					let others = 0;
					for (const [pid, b] of Object.entries(ledger.boards)) if (pid !== me) others += Number(b.running) || 0;
					othersRunning = others;
					boards = away ? Object.keys(ledger.boards).length + 1 : Math.max(1, Object.keys(ledger.boards).length);
					readAt = now;
					const fair = fairCapFor(ledger, B, me, currentRunning + queuedCount, away, now);
					const ramp = 2 + 2 * Math.floor((now - joinedAt) / 250);
					const allowed = Math.min(fair, ramp, Math.max(0, B - others));
					const grant = Math.max(0, Math.min(maxThreads, allowed - currentRunning));
					const nextRunning = currentRunning + grant;
					ownRunning = nextRunning;
					const nextWant = nextRunning + Math.max(0, queuedCount - 1);
					if (!away) {
						ledger.boards[me].running = nextRunning;
						ledger.boards[me].want = nextWant;
						ledger.boards[me].updated = now;
					} else if (nextRunning > 0) {
						ledger.boards[me] = { started: joinedAt, label, running: nextRunning, want: nextWant, updated: now };
					}
					return grant;
				});
			} catch {
				// Fail conservatively if the ledger lock could not be acquired: at most one worker if idle, else wait.
				const grant = currentRunning === 0 ? Math.min(maxThreads, 1) : 0;
				ownRunning = currentRunning + grant;
				return grant;
			}
		},
		release(currentRunning, queuedCount = 0) {
			ownRunning = currentRunning;
			if (Number.isInteger(fixed) && fixed > 0) return;
			try {
				withLedger(dir, ledger => {
					if (away && currentRunning === 0) { delete ledger.boards[me]; return; }
					if (ledger.boards[me]) {
						ledger.boards[me].running = currentRunning;
						ledger.boards[me].want = currentRunning + queuedCount;
						ledger.boards[me].updated = Date.now();
					}
				});
			} catch {}
		},
		boards: () => boards,
		// The number of workers this board runs now, written to the ledger with each read.
		reportLoad(running) { load = running; },
		// Gives its place back (a board waiting on another); share() still answers, as one more board among the others, so
		// whatever it runs meanwhile stays within the budget. rejoin() takes a place again.
		leave() {
			away = true;
			if (!joined) return;
			joined = false;
			try {
				withLedger(dir, ledger => {
					const running = Math.max(ownRunning, load());
					if (running === 0) delete ledger.boards[me];
					else if (ledger.boards[me]) { ledger.boards[me].running = running; ledger.boards[me].want = running; }
				});
			} catch {}
		},
		rejoin() {
			if (!away) return;
			away = false;
			read();
		},
	};
}

// Heaviest-first job queue over a worker budget (either a pool from joinPool() with atomic claim/release, or a plain
// share() function). A job: { weight, bytes (estimated stdout size), threads (workers it can use), group (jobs with
// one group may share a process), run(jobs, threads) -> Promise<results[]> }. submit() resolves with the job's result.
// Up to maxPerProcess light jobs of one group go to one process, while their total weight stays under maxPacketWeight
// (and estimated stdout under maxPacketBytes) so packets stay small in RAM while amortizing r-engine startup. While held()
// answers true (session-yield.mjs: an exclusive timing session), no job starts; running ones finish.
export function jobQueue(shareOrPool, { maxPerProcess = 64, minPacket = 2, maxPacketWeight = 8, maxPacketBytes = 8 * 1024 * 1024, trace = process.env.AV_BOARD_POOL_TRACE, held = null } = {}) {
	const pool = shareOrPool && typeof shareOrPool.claim === "function" ? shareOrPool : null;
	const share = pool ? () => pool.share() : shareOrPool;
	const queued = [];
	let running = 0, peak = 0, retryTimer = null, wantDropped = false;
	// (AV_BOARD_POOL_TRACE=<folder>: each change in the workers running, as "<ms since epoch> <running>" lines in
	// <folder>/<pid>.trace, so a measurement can add up every board exactly)
	const traced = () => { if (trace) try { fs.appendFileSync(path.join(trace, process.pid + ".trace"), Date.now() + " " + running + "\n"); } catch {} };
	const scheduleRetry = (ms = 150) => {
		if (!queued.length || retryTimer) return;
		// Keep this timer ref'd: a waiting board with running === 0 relies on it to keep the event loop alive.
		retryTimer = setTimeout(() => { retryTimer = null; pump(); }, ms);
	};
	const clearRetry = () => {
		if (retryTimer) { clearTimeout(retryTimer); retryTimer = null; }
	};
	const pump = () => {
		while (queued.length) {
			if (held?.()) {
				// (a held board asks the ledger for no more workers than it runs, so boards that do not wait get them)
				if (!wantDropped) { pool?.release(running, 0); wantDropped = true; }
				scheduleRetry(1000);
				break;
			}
			wantDropped = false;
			queued.sort((a, b) => b.job.weight - a.job.weight || a.seq - b.seq);
			const head = queued[0];
			const wantThreads = head.job.threads ?? 1;
			let threads, budget;
			if (pool) {
				threads = pool.claim(running, wantThreads, queued.length);
				if (threads <= 0) { scheduleRetry(); break; }
				budget = Math.max(running + threads, share());
			} else {
				budget = share();
				if (running >= budget) break;
				threads = Math.max(1, Math.min(wantThreads, budget - running));
			}
			const first = queued.shift();
			const total = queued.reduce((n, q) => n + q.job.weight, first.job.weight);
			const cap = Math.max(first.job.weight, Math.min(maxPacketWeight, Math.max(minPacket, total / Math.max(1, budget * 3))));
			const packet = [first];
			let weight = first.job.weight, bytes = first.job.bytes ?? 0;
			for (let i = 0; i < queued.length && packet.length < maxPerProcess;) {
				const q = queued[i];
				const qBytes = q.job.bytes ?? 0;
				if (q.job.group === first.job.group && (q.job.threads ?? 1) <= threads && weight + q.job.weight <= cap && bytes + qBytes <= maxPacketBytes) {
					packet.push(q); weight += q.job.weight; bytes += qBytes; queued.splice(i, 1);
				} else i++;
			}
			running += threads;
			peak = Math.max(peak, running);
			traced();
			first.job.run(packet.map(q => q.job), threads).then(results => {
				packet.forEach((q, k) => q.resolve(results[k]));
			}, error => packet.forEach(q => q.reject(error))).finally(() => {
				running -= threads;
				// Record the lower count before releasing the ledger slot so another board's trace never overlaps ours.
				traced();
				pool?.release(running, queued.length);
				wantDropped = false;
				pump();
			});
		}
		if (!queued.length) clearRetry();
	};
	let seq = 0;
	return {
		submit(job) {
			return new Promise((resolve, reject) => { queued.push({ job, resolve, reject, seq: seq++ }); queueMicrotask(pump); });
		},
		stats: () => ({ running, queued: queued.length, peak }),
	};
}
