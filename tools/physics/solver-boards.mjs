import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { spawn, spawnSync } from "node:child_process";
import { here } from "./scenario.mjs";
import { atomic } from "./archive.mjs";
import { comparableRows, readIndex } from "./board-index.mjs";

const names = ["legacy", "nextgen"];

function column(row) {
	return { status: row.status, reason: row.error ?? null, firstPH: row.first?.frame ?? null,
		matchesBranchB:row.matchesBranchB ?? null, branchUnconfirmed:Boolean(row.branchUnconfirmed),
		peakStuds: row.max?.position ?? null, coverage: row.timeCoverage ?? null, fixture: row.fixture };
}

export function compareBoards(legacy, nextgen) {
	if (!legacy.build || legacy.build !== nextgen.build) throw new Error("The solver boards need the same r-engine binary.");
	const cases = new Map(), solvers = {};
	for (const [index, report] of [legacy, nextgen].entries()) {
		const name = names[index];
		if (report.solver !== name) throw new Error("Unexpected solver in the " + name + " board.");
		const errors = {missing:0, incomplete:0, branchUnconfirmed:0, unavailable:0, other:0};
		solvers[name] = {scoreVersion:report.scoreVersion ?? 1, matchesBranchB:report.rows.filter(r=>r.matchesBranchB===true).length, studio: report.studio, flagFile: report.flagFile, totals: report.totals, errors };
		for (const row of report.rows) {
			if (row.status === "error") {
				if (row.error === "missing truth") errors.missing++;
				else if (row.error === "incomplete simulated-time coverage" || row.error === "incomplete birth-phase coverage") errors.incomplete++;
				else if (row.error === "branch unconfirmed") errors.branchUnconfirmed++;
				else if (row.reference?.coverage === "unavailable") errors.unavailable++;
				else errors.other++;
			}
			const entry = cases.get(row.name) ?? { name: row.name, source: row.source };
			if (entry[name] || entry.source !== row.source) throw new Error("Different or duplicate scenario source for " + row.name);
			entry[name] = column(row);
			cases.set(row.name, entry);
		}
	}
	const rows = [...cases.values()].sort((a,b) => a.name.localeCompare(b.name, "en"));
	// (under --ci the NextGen board scores only the scenes the regression gate guards; the corpus workflow scores the rest)
	if (rows.some(row => !row.legacy || (!row.nextgen && nextgen.scope !== "regression gate"))) throw new Error("The solver boards cover different scenario lists.");
	return { build: legacy.build, ...(nextgen.scope ? { nextgenScope: nextgen.scope } : {}), solvers, rows };
}

// One row of the paired scoreboard's scenario table.
export function scenarioLine(row) {
	const cell = text => text.split("\n")[0].replace(/\\/g, "\\\\").replace(/\|/g, "\\|");
	return "| " + [row.name, ...names.map(name => row[name] ? cell(row[name].reason ?? row[name].status) : "—"),
		row.nextgen?.matchesBranchB == null ? "—" : row.nextgen.matchesBranchB ? "yes" : "no"].join(" | ") + " |";
}

// Both boards at once: the NextGen board lists its scenes' runs (AV_PAIRED_RUNS_WRITE), and the legacy board takes its
// missing-truth rows from that list instead of running those scenes again (run.mjs). Each board writes its scoreboard
// once (--out, or --json without one), and the comparison reads each board's scoreboard.index.json (board-index.mjs).
// Their output is shown as before, legacy's then NextGen's. AV_BOARD_FAST=0 runs them one after the other as before.
const YIELD_LINE = /^Board (waits|goes on): /;

export async function pairedBoards(argv, opts) {
	if (process.env.AV_BOARD_FAST === "0") return pairedBoardsInTurn(argv, opts);
	const scratch = fs.mkdtempSync(path.join(os.tmpdir(), "r-engine-solver-boards-"));
	const out = opts.out ? path.resolve(opts.out) : !opts.ci && !opts.json ? path.join(here, "solver-boards","v2") : null;
	const owned = ["--out", "--json", "--solver", "--previous"];
	const args = argv.filter((arg,i) => !owned.includes(arg) && !owned.includes(argv[i-1]));
	const children = {};
	try {
		if (out === here || out === path.join(here, "nextgen")) throw new Error("Use a separate directory for the paired scoreboard.");
		const runsFile = path.join(scratch, "nextgen-runs.json");
		for (const solver of ["nextgen", "legacy"]) {
			const file = path.join(scratch, solver + ".json");
			const outputs = out ? ["--out", path.join(out, solver)] : ["--json", file];
			if (opts.previous) outputs.push("--previous", path.join(opts.previous, solver));
			const env = { ...process.env };
			if (solver === "nextgen") env.AV_PAIRED_RUNS_WRITE = runsFile;
			else { env.AV_PAIRED_RUNS_READ = runsFile; env.AV_PAIRED_PEER_PID = String(children.nextgen.child.pid ?? 0); }
			const child = spawn(process.execPath, [path.join(here, "run.mjs"), ...args, "--solver", solver, ...outputs], { env, windowsHide: true, stdio: ["ignore", "pipe", "pipe"] });
			const entry = { child, target: out ? path.join(out, solver, "scoreboard.json") : file, stdout: [], stderr: [], partial: "" };
			child.stdout.on("data", chunk => {
				entry.stdout.push(chunk);
				// (a board's wait for an exclusive session, session-yield.mjs, is told at once, not when the board ends)
				const lines = (entry.partial + chunk.toString("utf8")).split(/\r?\n/);
				entry.partial = lines.pop();
				for (const line of lines) if (YIELD_LINE.test(line)) console.log(solver + ": " + line);
			});
			child.stderr.on("data", chunk => entry.stderr.push(chunk));
			entry.done = new Promise(resolve => { child.on("error", error => resolve({ error })); child.on("close", code => resolve({ code })); });
			children[solver] = entry;
		}
		const compact = !opts?.full && process.env.AV_COMPACT_BOARD !== "0";
		const relayStdout = buf => {
			const lines = buf.toString("utf8").split(/\r?\n/).filter(l => !YIELD_LINE.test(l));
			if (!compact) return lines.join("\n");
			const kept = lines.filter(l => l !== "" && !/^Next: /.test(l));
			return kept.length ? kept.join("\n") + "\n" : "";
		};
		const reports = [];
		for (const solver of names) {
			const { done, stdout, stderr, target } = children[solver];
			const { code, error } = await done;
			process.stdout.write(relayStdout(Buffer.concat(stdout)));
			process.stderr.write(Buffer.concat(stderr));
			if (error) throw error;
			if (!fs.existsSync(target)) throw new Error(solver + " produced no scoreboard (exit " + code + ").");
			if (code !== 0) process.exitCode = 1;
			const index = readIndex(target);
			reports.push(index ? { build: index.build, solver: index.solver, studio: index.studio, scoreVersion: index.scoreVersion, flagFile: index.flagFile, totals: index.totals,
				...(index.scope ? { scope: index.scope } : {}), rows: comparableRows(index) } : JSON.parse(fs.readFileSync(target, "utf8")));
		}
		writePaired(compareBoards(...reports), out, opts);
	} finally {
		for (const { child } of Object.values(children)) if (child.exitCode === null) try { child.kill(); } catch {}
		fs.rmSync(scratch, {recursive:true, force:true});
	}
}

function pairedBoardsInTurn(argv, opts) {
	const scratch = fs.mkdtempSync(path.join(os.tmpdir(), "r-engine-solver-boards-"));
	const out = opts.out ? path.resolve(opts.out) : !opts.ci && !opts.json ? path.join(here, "solver-boards","v2") : null;
	const owned = ["--out", "--json", "--solver", "--previous"];
	const args = argv.filter((arg,i) => !owned.includes(arg) && !owned.includes(argv[i-1]));
	const reports = [];
	try {
		if (out === here || out === path.join(here, "nextgen")) throw new Error("Use a separate directory for the paired scoreboard.");
		for (const solver of names) {
			const file = path.join(scratch, solver + ".json");
			const outputs = out ? ["--out", path.join(out, solver)] : [];
			if (opts.previous) outputs.push("--previous", path.join(opts.previous, solver));
			const child = spawnSync(process.execPath, [path.join(here, "run.mjs"), ...args, "--solver", solver, "--json", file, ...outputs],
				{ stdio: "inherit", windowsHide: true });
			if (child.error) throw child.error;
			if (!fs.existsSync(file)) throw new Error(solver + " produced no scoreboard (exit " + child.status + ").");
			if (child.status !== 0) process.exitCode = 1;
			reports.push(JSON.parse(fs.readFileSync(file, "utf8")));
		}
		writePaired(compareBoards(...reports), out, opts);
	} finally {
		fs.rmSync(scratch, {recursive:true, force:true});
	}
}

// The comparison's console table, and its files when the boards have an --out directory (or --json).
function writePaired(board, out, opts) {
	const lines = ["# Physics solver comparison", "", "r-engine SHA-256 `" + board.build + "`", "",
		"| Solver | Studio reference | Exact | Within spread | Diverged | Matches B | Branch unconfirmed | Missing capture | Incomplete | Archive unavailable | Other errors |",
		"| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"];
	for (const name of names) {
		const {studio, totals, errors} = board.solvers[name];
		lines.push("| " + [name,studio,totals.exact,totals["within-spread"],totals.diverged,board.solvers[name].matchesBranchB,errors.branchUnconfirmed,errors.missing,errors.incomplete,errors.unavailable,errors.other].join(" | ") + " |");
	}
	console.log(lines.join("\n"));
	if (out) {
		lines.push("", "[Full legacy results](legacy/scoreboard.md) · [Full NextGen results](nextgen/scoreboard.md)", "",
			"| Scenario | Legacy | NextGen | Matches branch B |", "| --- | --- | --- | --- |");
		for (const row of board.rows) lines.push(scenarioLine(row));
		atomic(path.join(out, "scoreboard.md"), lines.join("\n") + "\n");
		atomic(path.join(out, "scoreboard.json"), JSON.stringify(board) + "\n");
	}
	if (opts.json) atomic(path.resolve(opts.json), JSON.stringify(board) + "\n");
}
