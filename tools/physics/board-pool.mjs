// How many ree workers a physics board runs at once, shared fairly by every board on the machine, and the queue that
// feeds them.
//
// Each board registers its process in a small ledger (%LOCALAPPDATA%\av-board-pool\slots.json, or
// ~/.cache/av-board-pool elsewhere; AV_BOARD_POOL_DIR overrides) and runs at most its share of a machine-wide budget
//   B = max(2, min(24, floor((free RAM MB - 5120) / 250), logical CPUs - 8))
// divided evenly among the boards registered (boards whose process has ended are dropped from the ledger). The share
// is read again as workers finish, so a board that starts or ends moves the others' shares within seconds. Before, each
// board ran four phase groups of eight workers at once (32 ree threads per board, 96 for three boards).
//
// The queue runs jobs heaviest first across every chunk of the board, so a heavy scene starts at once and light ones
// fill the workers around it, with no chunk waiting on another's slowest scene. A job runs alone or with other queued
// jobs that need exactly the same environment, one worker per ree process; ree's results are the same either way.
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

// The machine-wide worker budget for a free-memory reading (MB) and a logical CPU count.
export function machineBudget(freeMB = os.freemem() / 1048576, cpus = os.availableParallelism()) {
	return Math.max(2, Math.min(24, Math.floor((freeMB - 5120) / 250), cpus - 8));
}

const alive = pid => {
	if (pid === process.pid) return true;
	try { process.kill(pid, 0); return true; } catch (error) { return error.code === "EPERM"; }
};

// The ledger, read and changed under a lock file (a lock older than 10 s is a crashed writer's and is taken over).
function withLedger(dir, change) {
	fs.mkdirSync(dir, { recursive: true });
	const file = path.join(dir, "slots.json"), lock = path.join(dir, "slots.lock");
	const deadline = Date.now() + 5000;
	for (;;) {
		try { fs.closeSync(fs.openSync(lock, "wx")); break; }
		catch (error) {
			if (error.code !== "EEXIST") throw error;
			try { if (Date.now() - fs.statSync(lock).mtimeMs > 10_000) { fs.rmSync(lock, { force: true }); continue; } } catch {}
			if (Date.now() > deadline) throw new Error("the board pool's ledger stayed locked");
			Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 5 + Math.random() * 20);
		}
	}
	try {
		let ledger = { boards: {} };
		try { ledger = JSON.parse(fs.readFileSync(file, "utf8")); } catch {}
		if (!ledger || typeof ledger.boards !== "object" || ledger.boards === null) ledger = { boards: {} };
		for (const pid of Object.keys(ledger.boards)) if (!alive(Number(pid))) delete ledger.boards[pid];
		const result = change(ledger);
		const temp = file + "." + process.pid + ".tmp";
		fs.writeFileSync(temp, JSON.stringify(ledger));
		fs.renameSync(temp, file);
		return result;
	} finally { try { fs.rmSync(lock, { force: true }); } catch {} }
}

// This process's place in the ledger. share() is its current number of workers (at least 1).
export function joinPool({ env = process.env, budget = machineBudget, label = "" } = {}) {
	const dir = ledgerDirectory(env);
	const fixed = Number(env.AV_BOARD_WORKERS);
	let boards = 1, readAt = 0, joined = false, away = false, load = () => 0;
	const joinedAt = Date.now();
	const read = () => {
		try {
			boards = withLedger(dir, ledger => {
				// (a board that left counts the others and takes one share among them, without its place in the ledger)
				if (away) return Object.keys(ledger.boards).length + 1;
				ledger.boards[process.pid] ??= { started: Date.now(), label };
				// (the workers it runs now, for whoever watches the machine)
				ledger.boards[process.pid].running = load();
				return Math.max(1, Object.keys(ledger.boards).length);
			});
			if (!away) joined = true;
		} catch { boards = 1; }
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
			return Math.max(1, Math.min(Math.floor(budget() / boards), 2 + 2 * Math.floor(age / 250)));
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
			try { withLedger(dir, ledger => { delete ledger.boards[process.pid]; }); } catch {}
		},
		rejoin() {
			if (!away) return;
			away = false;
			read();
		},
	};
}

// Heaviest-first job queue over a worker budget. A job: { weight, threads (workers it can use: a heavy scene's physics
// steps spread over up to that many; its results are the same with any number), group (jobs with one group may share
// a process), run(jobs, threads) -> Promise<results[]> }. submit() resolves with the job's result. Up to maxPerProcess
// light jobs of one group go to one process, while their total weight stays under a share of what is queued (so the
// last processes stay short) or under minPacket seconds (a ree process takes about 0.14 s to start, a light job about
// 0.01 s: a full NextGen board started 1,130 processes for 4,540 jobs). A process counts its threads against the budget.
export function jobQueue(share, { maxPerProcess = 64, minPacket = 2, trace = process.env.AV_BOARD_POOL_TRACE } = {}) {
	const queued = [];
	let running = 0, peak = 0;
	// (AV_BOARD_POOL_TRACE=<folder>: each change in the workers running, as "<ms since epoch> <running>" lines in
	// <folder>/<pid>.trace, so a measurement can add up every board exactly)
	const traced = () => { if (trace) try { fs.appendFileSync(path.join(trace, process.pid + ".trace"), Date.now() + " " + running + "\n"); } catch {} };
	const pump = () => {
		for (let budget = share(); queued.length && running < budget; budget = share()) {
			queued.sort((a, b) => b.job.weight - a.job.weight || a.seq - b.seq);
			const first = queued.shift();
			const total = queued.reduce((n, q) => n + q.job.weight, first.job.weight);
			const cap = Math.max(first.job.weight, minPacket, total / Math.max(1, budget * 3));
			const packet = [first];
			let weight = first.job.weight;
			for (let i = 0; i < queued.length && packet.length < maxPerProcess;) {
				const q = queued[i];
				if (q.job.group === first.job.group && weight + q.job.weight <= cap) { packet.push(q); weight += q.job.weight; queued.splice(i, 1); }
				else i++;
			}
			const threads = Math.max(1, Math.min(Math.max(...packet.map(q => q.job.threads ?? 1)), budget - running));
			running += threads;
			peak = Math.max(peak, running);
			traced();
			first.job.run(packet.map(q => q.job), threads).then(results => {
				packet.forEach((q, k) => q.resolve(results[k]));
			}, error => packet.forEach(q => q.reject(error))).finally(() => {
				running -= threads;
				traced();
				pump();
			});
		}
	};
	let seq = 0;
	return {
		submit(job) {
			return new Promise((resolve, reject) => { queued.push({ job, resolve, reject, seq: seq++ }); queueMicrotask(pump); });
		},
		stats: () => ({ running, queued: queued.length, peak }),
	};
}
