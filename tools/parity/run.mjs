#!/usr/bin/env node
// Differential tests against the real engine: every probe in tools/parity/probes runs in r-engine and its printed lines are
// compared with what the same probe printed in a Roblox client (tools/parity/expected). README.md says how to read the
// table and how to capture a new expected set after a Roblox update.
//
//   node tools/parity/run.mjs [probe ...] [--r-engine <exe>] [--diff] [--json <file>] [--lines <file>] [--write-known]
//   node tools/parity/run.mjs --no-batch [...]               # each probe in an `r-engine run` process of its own, instead of
//                                                            # all of them as the jobs of one `r-engine run --batch`
//   node tools/parity/run.mjs --capture [probe ...]          # run the probes in the real engine (R_ENGINE_PARITY_CAPTURE)
//   node tools/parity/run.mjs ui_signals --r-interface <checkout>    # through r-interface, a host that adds a GUI layout
//   node tools/parity/run.mjs --server [...]                 # the probes as a server's script: expected/server and
//                                                            # known-server.json, r-engine with --run-context server
//   node tools/parity/run.mjs --loopback [...]               # the paired probes (probes/loopback): a server and its client
//                                                            # in one play session, expected/loopback and known-loopback.json,
//                                                            # r-engine with --run-context loopback
//   node tools/parity/run.mjs --real-assets [--server] [...] # the probes that load an animation tools/parity/animations
//                                                            # stands in for, on the real asset (where this machine
//                                                            # fetches it) instead of the stand-in
import { spawnSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const REPO = path.resolve(HERE, "..", "..");
const PROBES = path.join(HERE, "probes");
const EXPECTED = path.join(HERE, "expected");
const KNOWN = path.join(HERE, "known.json");
// The server's set: each probe run as a server Script (capture_sim.py), and r-engine with --run-context server
const EXPECTED_SERVER = path.join(EXPECTED, "server");
const KNOWN_SERVER = path.join(HERE, "known-server.json");
// The paired set: each probe a server's half and a client's half of one play session (loopback.luau), r-engine with
// --run-context loopback
const PROBES_LOOPBACK = path.join(PROBES, "loopback");
const EXPECTED_LOOPBACK = path.join(EXPECTED, "loopback");
const KNOWN_LOOPBACK = path.join(HERE, "known-loopback.json");
// The clips the probes' animation ids load (r-engine's --animations): made for the tests with what the probes read of the real
// assets, so a run with no asset access (a CI runner) prints what the real engine printed (README.md "Animation assets").
// tests/parity.rs passes the same folder.
const ANIMATIONS = path.join(HERE, "animations");
// Clips made for the tests, no asset's stand-ins: a probe whose line says "-- parity: clips" plays them by their ids, which the
// capture serves offline (capture_sim.py), and r-engine from this folder in every run (README.md "Animation assets").
const CLIPS = path.join(HERE, "clips");
// A paired probe's place with StarterPlayer.AvatarJointUpgrade Disabled ("-- parity: loopback joints=off"; capture_sim.py makes the
// real session's place so)
const JOINTS_OFF = path.join(HERE, "places", "joints-off.project.json");
const BASEPLATE = path.join(HERE, "places", "baseplate.project.json");

// The asset ids tools/parity/animations stands in for (its `<id>.rbxmx` files)
export function standInIds() {
	return fs.readdirSync(ANIMATIONS).filter(name => name.endsWith(".rbxmx")).map(name => name.slice(0, -6)).sort();
}

export function probeNames() {
	return fs.readdirSync(PROBES).filter(name => name.endsWith(".luau")).map(name => name.slice(0, -5)).sort();
}

let _preludeCache = null;
let _loopbackHelpersCache = null;
function cachedPrelude() {
	return (_preludeCache ??= fs.readFileSync(path.join(HERE, "prelude.luau"), "utf8"));
}
function cachedLoopbackHelpers() {
	return (_loopbackHelpersCache ??= fs.readFileSync(path.join(HERE, "loopback.luau"), "utf8"));
}

// The text both engines run: the prelude, then the probe. Line numbers in error messages are made relative to the
// prelude's first line (P.err), so the same probe gives the same text wherever it is wrapped.
export function body(name) {
	const prelude = cachedPrelude();
	const probe = fs.readFileSync(path.join(PROBES, `${name}.luau`), "utf8");
	// a probe that fails prints one comparable line instead of ending the run differently in each engine
	// (P.base is the line above the probe's first, so "@<n>:" in an error is the probe's own line n)
	return `${prelude}\nP.base = debug.info(1, "l") local __ParityOk, __ParityError = pcall(function()\n${probe}\nend)\nif not __ParityOk then\n\tprint("probe-error " .. P.err(__ParityError))\nend\n`;
}

export function loopbackProbeNames() {
	if (!fs.existsSync(PROBES_LOOPBACK)) return [];
	return fs.readdirSync(PROBES_LOOPBACK).filter(name => name.endsWith(".luau")).map(name => name.slice(0, -5)).sort();
}

// One side of a paired probe (probes/loopback/<name>.luau: lines both sides run, then `--- server` and the server's lines,
// then `--- client` and the client's): the whole file with the other side's lines blanked, so an error's "@<n>:" is the
// file's own line n on either side. Its print collects the lines, and loopback.luau's __LoopbackFinish sends the server's
// to the client, which prints both sides' (`server: ...`, then `client: ...`) with the engine's print. tests/parity.rs
// builds the same text.
export function loopbackText(name, side) {
	const prelude = cachedPrelude();
	const helpers = cachedLoopbackHelpers();
	const lines = fs.readFileSync(path.join(PROBES_LOOPBACK, `${name}.luau`), "utf8").replace(/\r\n/g, "\n").split("\n");
	// (a probe of several clients, "clients=<n>": each side knows how many there are; loopback.luau)
	const clients = loopbackClients(name);
	const header = clients > 1 ? `local __LoopbackClients = ${clients}\n` : "";
	let section = "both";
	const kept = lines.map(line => {
		const marker = line.match(/^--- (server|client)\s*$/);
		if (marker) {
			section = marker[1];
			return line;
		}
		return section === "both" || section === side ? line : "";
	});
	return `${header}${LOOPBACK_COLLECT}\n${prelude}\n${helpers}\nP.base = debug.info(1, "l") local __ParityOk, __ParityError = pcall(function()\n${kept.join("\n")}\nend)\nif not __ParityOk then\n\tprint("probe-error " .. P.err(__ParityError))\nend\n__LoopbackFinish(__LoopbackLines, __LoopbackRealPrint)\n`;
}

// How many real clients a paired probe's session has: "-- parity: loopback clients=<n>" (each running the client's half), else
// one (a probe's "players=<n>" adds clients that run nothing, which r-engine's server stands in for with Context.Join)
export function loopbackClients(name) {
	const probe = fs.readFileSync(path.join(PROBES_LOOPBACK, `${name}.luau`), "utf8");
	const match = probe.match(/--\s*parity:[^\r\n]*\bclients=(\d+)/);
	return match ? Number(match[1]) : 1;
}

// Whether a paired probe's place has its characters' joints not upgraded: "-- parity: loopback joints=off" (the project
// places/joints-off.project.json sets StarterPlayer.AvatarJointUpgrade Disabled, as capture_sim.py sets the real session's place)
export function loopbackJointsOff(name) {
	const probe = fs.readFileSync(path.join(PROBES_LOOPBACK, `${name}.luau`), "utf8");
	return /--\s*parity:[^\r\n]*\bjoints=off\b/.test(probe);
}

// Whether a paired probe runs with r-engine's physics (a real session always has it): "-- parity: loopback physics=on"
export function loopbackPhysics(name) {
	const probe = fs.readFileSync(path.join(PROBES_LOOPBACK, `${name}.luau`), "utf8");
	return /--\s*parity:[^\r\n]*\bphysics=on\b/.test(probe);
}

// A roster of `clients` real clients as the real session has them: users 1 to n, each named Player
export function loopbackRoster(clients) {
	return JSON.stringify(Array.from({ length: clients }, (_, index) => ({ identity: { userId: index + 1, name: "Player" } })));
}

// Each side's print collects its lines (loopback.luau prints them when both sides are done)
export const LOOPBACK_COLLECT = `local __LoopbackLines, __LoopbackRealPrint = {}, print
local function print(...)
	local Parts = table.pack(...)
	for Index = 1, Parts.n do
		Parts[Index] = tostring(Parts[Index])
	end
	table.insert(__LoopbackLines, table.concat(Parts, " ", 1, Parts.n))
end`;

// Header lines of an expected file start with "# ".
export function readExpected(name, server = false, loopback = false) {
	const file = path.join(loopback ? EXPECTED_LOOPBACK : server ? EXPECTED_SERVER : EXPECTED, `${name}.txt`);
	if (!fs.existsSync(file)) return null;
	const text = fs.readFileSync(file, "utf8").replace(/\r\n/g, "\n");
	const lines = text.split("\n");
	if (lines.at(-1) === "") lines.pop();
	return { header: lines.filter(line => line.startsWith("# ")), lines: lines.filter(line => !line.startsWith("# ")) };
}

// A probe's options, from a line "-- parity: identity=4 device=desktop rendered flag=FFlagEnableLoadModule" (capture_sim.py
// reads the same line; "flag" names one engine flag the capture turns on).
export function probeOptions(name) {
	const probe = fs.readFileSync(path.join(PROBES, `${name}.luau`), "utf8");
	const match = probe.match(/--\s*parity:([^\r\n]*)/);
	const options = {};
	for (const word of match ? match[1].trim().split(/\s+/).filter(Boolean) : []) {
		const [key, value] = word.split("=");
		options[key] = value ?? true;
	}
	return options;
}

export function readKnown(server = false, loopback = false) {
	const file = loopback ? KNOWN_LOOPBACK : server ? KNOWN_SERVER : KNOWN;
	if (!fs.existsSync(file)) return {};
	return JSON.parse(fs.readFileSync(file, "utf8"));
}

// Whether a probe runs on a server too: not one that needs a client's screen (a device or a renderer), nor one r-engine runs as a
// plugin's code ("context=edit")
export function serverProbe(name) {
	const options = probeOptions(name);
	// (a probe captured by hand has its client's capture only: a server run would print lines nothing judges)
	return !options.device && !options.rendered && !options.context && !options.topbar && options.capture !== "hand";
}

// ("topbar": a probe of Roblox's top bar, captured on a client running its core scripts with a 58 px inset on a 1280 x 720 screen;
// r-engine runs it with a client profile of that device. capture_sim.py runs no core scripts, so --capture leaves it out: README.md)
export const TOPBAR_PROFILE = JSON.stringify({ device: { topbarInset: 58, viewport: [1280, 720] } });
// ("rendered": a probe captured on a rendered desktop client, 1920 x 1080 at device scale 1 under a 58 px top-bar inset, with no
// core scripts)
export const RENDERED_PROFILE = JSON.stringify({ device: { topbarInset: 58, viewport: [1920, 1080] } });
// ("topbar=gamepad": the same on a client whose only input is a gamepad)
export const TOPBAR_GAMEPAD_PROFILE = JSON.stringify({ device: { kind: "gamepad", topbarInset: 58, viewport: [1280, 720] } });

function defaultREngine() {
	const exe = path.join(REPO, "target", "release", process.platform === "win32" ? "r-engine.exe" : "r-engine");
	return fs.existsSync(exe) ? exe : null;
}

// The probe's print collects its lines and the harness prints them when the probe has ended, as a real engine's test runner
// does (capture_sim.py: the job's own print is a collector), so the probe's lines never reach LogService.MessageOut, which
// a probe may be listening to. tests/parity.rs wraps the same way.
export const HARNESS_PRINT = `local __ParityLines, __ParityRealPrint = {}, print
local function print(...)
	local Parts = table.pack(...)
	for Index = 1, Parts.n do
		Parts[Index] = tostring(Parts[Index])
	end
	table.insert(__ParityLines, table.concat(Parts, " ", 1, Parts.n))
end`;
export const HARNESS_FLUSH = `for _, Line in __ParityLines do
	__ParityRealPrint(Line)
end
__ParityRealPrint("@done")`;

// A probe's `r-engine run`: the harness's text, the name of the file it is (the harness's module is named by it, so it is the
// same whether the file is written or the text given with a batch's job), and the run's other arguments.
export function rEngineRun(name, scratch, server = false, realAssets = false) {
	const harness = path.join(scratch, `${name}.luau`);
	const text = `return function(Context)\n${HARNESS_PRINT}\n${body(name)}\n${HARNESS_FLUSH}\nend\n`;
	// (the server capture's place has ServerScriptService.LoadStringEnabled on; a probe's "flag=" names an engine flag it needs on;
	// "context=edit" runs it as a plugin's code, in r-engine's edit run context: a probe captured at identity 4, which has the
	// Plugin capability a game script lacks)
	const options = probeOptions(name);
	const context = server ? ["--run-context", "server", "--load-string"] : options.context === "edit" ? ["--mode", "edit", "--run-context", "edit"] : [];
	if (options.flag === "FFlagEnableLoadModule") context.push("--load-module");
	// ("identity=4": a probe the capture ran at the command bar's identity: the harness's own code runs at it, as the capture's job
	// did, and the scripts it starts at a game script's. "identity=2" with "context=edit": an edit run whose code is a game
	// script's, held to a plugin's capture)
	if (options.identity === "4" || options.identity === "2") context.push("--identity", options.identity);
	// ("studio=false": a probe of what a running game refuses that Studio allows, as the capture's client and server are one:
	// `--studio false`, r-engine's live game)
	if (options.studio === "false") context.push("--studio", "false");
	context.push("--animations", realAssets ? CLIPS : `${ANIMATIONS};${CLIPS}`);
	// ("timeout=<seconds>": the script timeout the capture set with ScriptContext:SetTimeout, which a game script may not call;
	// the run goes on past timeouts, as a client does)
	if (options.timeout) context.push("--script-timeout", String(options.timeout), "--max-script-timeouts", "0");
	if (options.topbar && !server) context.push("--client-profile", options.topbar === "gamepad" ? TOPBAR_GAMEPAD_PROFILE : TOPBAR_PROFILE);
	// ("device=phone": captured on the sim's phone, an 844 x 390 touch screen; r-engine's phone preset is that device)
	if (options.device === "phone" && !server) context.push("--client-profile", "phone");
	// ("device=desktop rendered": captured on a rendered 1920 x 1080 desktop client at device scale 1, whose GUI sits below a
	// 58 px top-bar inset)
	else if (options.rendered && !options.topbar && !server) context.push("--client-profile", RENDERED_PROFILE, "--scale", "1");
	// (300 s of the run's clock, the capture's cap on one job: a probe may wait on the engine, ten seconds a translator)
	return { harness, text, seconds: 300, args: ["--roots", emptyRoot(scratch), "--seconds", "300", ...context] };
}

// A paired probe's `r-engine run --run-context loopback`: the harness's Server and Client run the probe's two sides; the client
// prints both sides' lines (loopback.luau), then `@done`.
export function rEngineRunLoopback(name, scratch) {
	const harness = path.join(scratch, `${name}.luau`);
	// (several clients: each runs the client's half and client 1, which prints every side's lines, ends the run)
	const clients = loopbackClients(name);
	const done = clients > 1 ? `if P.client == 1 then __LoopbackRealPrint("@done") end` : `__LoopbackRealPrint("@done")`;
	const text = `return {\n\tServer = function(Context)\n${loopbackText(name, "server")}\nend,\n\tClient = function(Context)\n${loopbackText(name, "client")}\n${done}\nend,\n}\n`;
	const roster = clients > 1 ? ["--client-profile", loopbackRoster(clients)] : [];
	const physics = loopbackPhysics(name) ? ["--physics", "on"] : [];
	// The tools and spawn captures have a supporting floor with its top at Y = 0.
	let place;
	if (loopbackJointsOff(name)) place = ["--rojo", JOINTS_OFF];
	else if (name === "character_tools" || name === "character_spawn") place = ["--rojo", BASEPLATE];
	else place = ["--roots", emptyRoot(scratch)];
	return { harness, text, seconds: 120, args: [...place, "--seconds", "120", "--run-context", "loopback", ...roster, ...physics, "--animations", `${ANIMATIONS};${CLIPS}`] };
}

// The probes' project: a folder with nothing in it
function emptyRoot(scratch) {
	const empty = path.join(scratch, "empty");
	fs.mkdirSync(empty, { recursive: true });
	return empty;
}

// How long a run in a process of its own may take on the clock before this process stops it, in milliseconds: the
// process's own cap (its `--max-wall-seconds`, else R_ENGINE_MAX_WALL_SECONDS, else watchdog.rs's ten minutes and 20 s for
// each of the run's seconds) and half a minute for its start and its end. A run without a cap of its own (0) is held to
// the same default: a process that neither ends nor is stopped would hold this one, and whatever runs it, for ever.
// R_ENGINE_RUN_TIMEOUT_MS overrides it (tests, callers).
export function aloneTimeoutMs(run, environment = process.env) {
	const override = Number(environment.R_ENGINE_RUN_TIMEOUT_MS?.trim() || NaN);
	if (Number.isFinite(override) && override > 0) return Math.min(2_147_483_647, Math.ceil(override));
	const at = run.args.indexOf("--max-wall-seconds");
	const named = at >= 0 ? Number(run.args[at + 1]) : NaN;
	const fromEnvironment = Number(environment.R_ENGINE_MAX_WALL_SECONDS?.trim() || NaN);
	const fallback = 600 + 20 * run.seconds;
	const own = Number.isFinite(named) ? named : Number.isFinite(fromEnvironment) ? fromEnvironment : fallback;
	return Math.min(2_147_483_647, Math.ceil((own > 0 ? own : fallback) * 1000) + 30_000);
}

// One run (rEngineRun's or rEngineRunLoopback's) in an `r-engine run` process of its own, its harness written to its file: the printed
// lines (the run's own `@done` dropped), the errors and warnings scripts and the engine reported (output, not failures: a
// real engine reports them too), and why the run failed if it did. The process is stopped when it outlasts
// aloneTimeoutMs: the run is then reported as failed, like one that crashed.
function runAlone(rEngine, run) {
	fs.writeFileSync(run.harness, run.text);
	const timeout = aloneTimeoutMs(run);
	const result = spawnSync(rEngine, ["run", "--harness", run.harness, ...run.args], {
		encoding: "utf8", maxBuffer: 256 * 1024 * 1024, windowsHide: true, timeout, killSignal: "SIGKILL",
	});
	if (result.error?.code === "ETIMEDOUT") {
		return { lines: [], messages: [], errors: [`r-engine did not end within ${Math.round(timeout / 100) / 10} s on the clock and was stopped`] };
	}
	let summary;
	try {
		summary = JSON.parse((result.stdout || "").trim().split("\n").at(-1));
	} catch {
		return { lines: [], messages: [], errors: [`r-engine exited ${result.status}: ${(result.stderr || "").trim().split("\n").slice(-3).join(" / ")}`] };
	}
	return readSummary(summary);
}

// One probe through `r-engine run`, in a process of its own
export function runInREngine(name, rEngine, scratch, server = false, realAssets = false) {
	return runAlone(rEngine, rEngineRun(name, scratch, server, realAssets));
}

// One paired probe through `r-engine run --run-context loopback`, in a process of its own
export function runInREngineLoopback(name, rEngine, scratch) {
	return runAlone(rEngine, rEngineRunLoopback(name, scratch));
}

// A run's summary read: its printed lines (its `@done` dropped), the other output lines, and why it failed if it did
function readSummary(summary) {
	const lines = [];
	const errors = [];
	const messages = [];
	for (const entry of summary.output || []) {
		if (entry.kind === "print" && entry.message !== "@done") {
			const msg = String(entry.message);
			if (msg.indexOf("\n") < 0) lines.push(msg);
			else for (const part of msg.split("\n")) lines.push(part);
		} else if (entry.kind !== "print") {
			const msg = String(entry.message);
			const nl = msg.indexOf("\n");
			messages.push(`${entry.side ? `${entry.side} ` : ""}${entry.kind}: ${nl < 0 ? msg : msg.slice(0, nl)}`);
		}
	}
	if (!summary.done) errors.push(`the probe did not finish (status ${summary.status}${summary.failure ? `: ${summary.failure}` : ""})`);
	return { lines, messages, errors };
}

// The exit codes an `r-engine run` prints its summary with (docs/cli.md "Exit codes"): it finished, its harness or a frame
// failed, or its script timeouts stopped it. With any other a run of its own prints none (a wall-clock cap, a crash).
const SUMMARY_EXITS = [0, 1, 126];

// How many of a batch's runs go on at once: the probes do not share a clock or a DataModel (each has its own engine and
// VM), so they only share the processors. One more for every BATCH_WORKER_RUNS runs, to BATCH_WORKERS and the processors:
// each holds an engine's memory, and with few runs the process's own start is most of the time (measured on 4 processors,
// 23 probes: 1 worker 0.69 s and 86 MB in the process, 2 workers 0.51 s and 93 MB, 4 workers 0.42 s and 107 MB; all 228
// probes with 4 workers 29 s, 67 s as a process each; on 16 processors, all 346 client probes with 4 workers 55.5 s, with
// 12 workers 20.7 s, and the same lines, byte for byte, in every probe of the three sets). R_ENGINE_PARITY_WORKERS=<n> sets
// the cap instead (4 was the cap before).
const BATCH_WORKERS = 12;
const BATCH_WORKER_RUNS = 12;
export function batchWorkers(runs, processors = os.availableParallelism(), cap = workerCap(process.env.R_ENGINE_PARITY_WORKERS)) {
	return Math.max(1, Math.min(cap, processors, Math.ceil(runs / BATCH_WORKER_RUNS)));
}

// R_ENGINE_PARITY_WORKERS' cap on a batch's workers, a whole number from 1 up; BATCH_WORKERS without one
export function workerCap(value) {
	const cap = Number(value?.trim() || NaN);
	return Number.isSafeInteger(cap) && cap >= 1 ? cap : BATCH_WORKERS;
}

// A batch's jobs in the order its workers take them: a run with a script timeout (timeout=<seconds>) first, as it keeps
// its worker busy until its work clock passes the limit, again and again (timeout_points: 13.6 s of one core, against 26 s
// of cores for the client set's 345 other probes together, measured in one batch), so the batch ends when the longest run
// does rather than that long after a worker reached it. The rest keep their order; results are read by id, so the order
// changes no output.
export function longestFirst(jobs) {
	const timed = (job) => job.args.includes("--script-timeout");
	return [...jobs.filter(timed), ...jobs.filter(job => !timed(job))];
}

// A run's arguments without `--max-output-bytes <n>`: what bounds a job's output inside a batch, where every job's
// output is held in one process and printed on one line
function withoutOutputCap(args) {
	const at = args.indexOf("--max-output-bytes");
	return at < 0 ? args : [...args.slice(0, at), ...args.slice(at + 2)];
}

// Several runs (rEngineRun's or rEngineRunLoopback's, either as an array preserving duplicates or as an object keyed by probe
// name) through ONE `r-engine run --batch` process, which reads the jobs from its standard input and each job's harness text
// from its job: no file is written, and the process starts once (a run of its own takes a process, on Windows a console
// host with it, and the engine's start for every probe). Each job is a run of its own in every other way: its own engine,
// VM and DataModel, the arguments a process of its own gets, an independent per-probe wall-clock cap, and a 256 MiB
// per-probe output cap matching `runAlone`.
//
// An explicit supervisor wall-clock timeout guards the batched `spawnSync` call so a stuck batch process cannot hang
// indefinitely and falls back cleanly to one-shot `runAlone` execution.
//
// A probe is read from the batch only when its job ended as a run of its own ends with a summary (SUMMARY_EXITS). Any
// other probe (its job hit the cap or output cap, the batch timed out, crashed or printed nothing, was killed, or is an
// older r-engine's that knows no job text) runs again in a process of its own, so what is reported for it is what `--no-batch`
// reports.
export function runBatch(rEngine, runs) {
	const asArray = Array.isArray(runs);
	const items = asArray
		? runs.map((run, index) => ({ id: String(index), run }))
		: Object.keys(runs).map(name => ({ id: name, run: runs[name] }));
	const byId = Object.create(null);
	if (items.length > 1) {
		// (a process's own cap, watchdog.rs: R_ENGINE_MAX_WALL_SECONDS, else ten minutes and 20 s for each of the run's seconds; 0 is none)
		const fromEnvironment = Number(process.env.R_ENGINE_MAX_WALL_SECONDS?.trim() || NaN);
		const workers = batchWorkers(items.length);
		let maxCapSeconds = 0;
		const jobs = items.map(({ id, run }) => {
			const cap = Number.isFinite(fromEnvironment) ? fromEnvironment : 600 + 20 * run.seconds;
			if (cap > maxCapSeconds) maxCapSeconds = cap;
			return {
				id,
				harness: run.text,
				args: [
					"--harness", run.harness,
					...run.args,
					...(run.args.includes("--max-output-bytes") ? [] : ["--max-output-bytes", String(256 * 1024 * 1024)]),
					...(cap > 0 && !run.args.includes("--max-wall-seconds") ? ["--max-wall-seconds", String(cap)] : []),
				],
			};
		});
		// Explicit supervisor timeout on the batched process: R_ENGINE_BATCH_TIMEOUT_MS overrides for tests/callers, else
		// derived from the waves of jobs times the per-job cap plus startup/teardown headroom (minimum 30 s).
		const envTimeoutMs = Number(process.env.R_ENGINE_BATCH_TIMEOUT_MS?.trim() || NaN);
		const waves = Math.ceil(jobs.length / workers);
		const perJobMs = maxCapSeconds > 0 ? maxCapSeconds * 1000 : 1200 * 1000;
		const supervisorTimeoutMs = Number.isFinite(envTimeoutMs) && envTimeoutMs > 0
			? envTimeoutMs
			: Math.min(2_147_483_647, Math.max(30_000, waves * perJobMs + 30_000));
		const result = spawnSync(rEngine, ["run", "--batch", "-"], {
			input: JSON.stringify({ workers, jobs: longestFirst(jobs) }),
			maxBuffer: 1024 * 1024 * 1024,
			timeout: supervisorTimeoutMs,
			windowsHide: true,
			// (Windows: with no console of its own the process needs no console host started for it; r-engine ends when this
			// process is gone, which a console's Ctrl+C would otherwise tell it)
			detached: process.platform === "win32",
		});
		let results = [];
		if (!result.error && result.status === 0 && result.stdout) {
			try {
				const raw = result.stdout.toString("utf8");
				let end = raw.length;
				while (end > 0 && raw.charCodeAt(end - 1) <= 32) end--;
				const nl = raw.lastIndexOf("\n", end - 1);
				results = JSON.parse(nl < 0 ? raw.slice(0, end) : raw.slice(nl + 1, end)).results || [];
			} catch {
				results = [];
			}
		}
		const validIds = new Set(items.map(item => item.id));
		for (const entry of results) {
			if (entry && validIds.has(entry.id) && entry.summary && SUMMARY_EXITS.includes(entry.code)) {
				byId[entry.id] = readSummary(entry.summary);
			}
		}
	}
	// (a process of its own is bounded by its own buffer, as `--no-batch` runs are: a job's output cap is the batch's)
	for (const { id, run } of items) byId[id] ??= runAlone(rEngine, { ...run, args: withoutOutputCap(run.args) });
	if (asArray) return items.map(({ id }) => byId[id]);
	return byId;
}

// One probe through r-interface, which adds a GUI layout and a renderer to r-engine: `r-interface render` of the body as
// a fixture, in play mode on the probe's device, on the capture client's screen (1920x1080 at scale 1 under a 58 px
// top-bar inset, as a probe's coordinates line prints it), for 5 s of game time or the probe's "-- parity: r-interface-time=<s>".
// R_INTERFACE_BIN picks an r-interface build, as for r-interface itself.
export function runInRInterface(name, checkout, scratch) {
	const fixture = path.join(scratch, `${name}.luau`);
	fs.writeFileSync(fixture, `return function(Target)\n${HARNESS_PRINT}\n${body(name)}\n${HARNESS_FLUSH}\nend\n`);
	const out = path.join(scratch, `${name}-r-interface`);
	const options = probeOptions(name);
	const device = String(options.device || "desktop");
	const time = String(Number(options["r-interface-time"]) > 0 ? Number(options["r-interface-time"]) : 5);
	const result = spawnSync(process.execPath, [path.join(checkout, "cli", "r-interface.mjs"), "render", "--fixture", fixture, "--mode", "play",
		"--device", device, "--topbar-inset", "58", "--viewport", "1920x1080", "--scale", "1", "--time", time, "--out", out], {
		encoding: "utf8", cwd: checkout, maxBuffer: 256 * 1024 * 1024, windowsHide: true,
	});
	let scene;
	try {
		scene = JSON.parse(fs.readFileSync(path.join(out, "scene.json"), "utf8"));
	} catch {
		return { lines: [], messages: [], errors: [`r-interface exited ${result.status}: ${(result.stderr || "").trim().split("\n").slice(-3).join(" / ")}`] };
	}
	const lines = [];
	const messages = [];
	let done = false;
	for (const entry of scene.diagnostics?.output || []) {
		if (entry.kind === "print" && entry.message === "@done") done = true;
		else if (entry.kind === "print") lines.push(...String(entry.message).split("\n"));
		else messages.push(`${entry.kind}: ${String(entry.message).split("\n")[0]}`);
	}
	return { lines, messages, errors: done ? [] : [`the probe did not finish within r-interface's ${time} seconds (a longer probe says "-- parity: r-interface-time=<s>")`] };
}

// A line diff (longest common subsequence), as [kind, expectedIndex, actualIndex] with kind " ", "-" or "+".
//
// The lines the two start with in common are paired first and no table is made for them: the walk below pairs two equal
// lines it stands at whatever the table says, and the table's other entries are about the lines after them only, so the
// result is the one a table of all the lines gives. Equal outputs, which nearly every probe's are, take a pass over
// their lines and no table at all (a table of two 10,000-line outputs was 400 MB).
export function diffLines(expected, actual) {
	const n = expected.length, m = actual.length;
	let start = 0;
	while (start < n && start < m && expected[start] === actual[start]) start++;
	const out = [];
	for (let index = 0; index < start; index++) out.push([" ", index, index]);
	if (start === n && start === m) return out;
	// (rows and columns `start` and after: the entries the walk reads from there on)
	const table = Array.from({ length: n + 1 }, (_, row) => row < start ? null : new Uint32Array(m + 1));
	for (let i = n - 1; i >= start; i--) {
		for (let j = m - 1; j >= start; j--) {
			table[i][j] = expected[i] === actual[j] ? table[i + 1][j + 1] + 1 : Math.max(table[i + 1][j], table[i][j + 1]);
		}
	}
	let i = start, j = start;
	while (i < n || j < m) {
		if (i < n && j < m && expected[i] === actual[j]) {
			out.push([" ", i++, j++]);
		} else if (j < m && (i === n || table[i][j + 1] >= table[i + 1][j])) {
			out.push(["+", null, j++]);
		} else {
			out.push(["-", i++, null]);
		}
	}
	return out;
}

// Compare a probe's lines with the expected ones: every expected line r-engine did not print is a difference, unless
// known.json lists it (by the start of the expected line) as a known one.
export function compare(name, expected, actual, known) {
	const notes = known[name] || [];
	const diff = diffLines(expected, actual);
	const missing = diff.filter(([kind]) => kind === "-").map(([, i]) => expected[i]);
	const extra = diff.filter(([kind]) => kind === "+").map(([, , j]) => actual[j]);
	const knownLines = [];
	const unknownLines = [];
	for (const line of missing) {
		const note = notes.find(entry => line.startsWith(entry.line));
		(note ? knownLines : unknownLines).push(line);
	}
	const stale = notes.filter(entry => !missing.some(line => line.startsWith(entry.line))).map(entry => entry.line);
	return { total: expected.length, same: expected.length - missing.length, known: knownLines, unknown: unknownLines, extra, stale, diff };
}

function pad(text, width) {
	text = String(text);
	return text.length >= width ? text : text + " ".repeat(width - text.length);
}

function capture(names, server = false, loopback = false) {
	const command = process.env.R_ENGINE_PARITY_CAPTURE;
	if (!command) {
		console.error("parity: --capture runs the probes in the real engine through the command R_ENGINE_PARITY_CAPTURE names; README.md says what it is given and must write");
		process.exit(2);
	}
	// (a top-bar probe needs the client's core scripts, which capture_sim.py does not run: README.md says how it was captured)
	const topbar = names.filter(name => !loopback && probeOptions(name).topbar);
	for (const name of topbar) console.error(`parity: ${name}: a top-bar probe, left out: capture it on a client running its core scripts (README.md)`);
	// (a probe captured in Studio's edit session, as a plugin's code, which no capture command runs: README.md says how)
	const studio = names.filter(name => !loopback && probeOptions(name).capture === "studio");
	for (const name of studio) console.error(`parity: ${name}: captured in a Studio edit session by hand, left out (README.md)`);
	// (a probe of what the capture command's engine lacks, a Studio beta's members, captured in a Studio play test: README.md says how)
	const hand = names.filter(name => !loopback && probeOptions(name).capture === "hand");
	for (const name of hand) console.error(`parity: ${name}: captured in a Studio play test by hand, left out (README.md)`);
	names = names.filter(name => !topbar.includes(name) && !studio.includes(name) && !hand.includes(name));
	if (!names.length) return;
	const scratch = fs.mkdtempSync(path.join(os.tmpdir(), "r-engine-parity-"));
	const input = path.join(scratch, "bodies.json");
	const output = path.join(scratch, "outputs.json");
	// (a paired probe gives each side's whole text: the server's runs as a server Script, the client's as the client's job)
	const entry = name => loopback ? { name, loopback: true, server: loopbackText(name, "server"), client: loopbackText(name, "client") }
		: server ? { name, body: body(name), server: true } : { name, body: body(name) };
	fs.writeFileSync(input, JSON.stringify(names.map(entry)));
	const result = spawnSync(`${command} "${input}" "${output}"`, { stdio: "inherit", shell: true, windowsHide: true, cwd: REPO });
	if (result.status !== 0 || !fs.existsSync(output)) {
		console.error(`parity: the capture command failed (exit ${result.status})`);
		process.exit(1);
	}
	const captured = JSON.parse(fs.readFileSync(output, "utf8"));
	const folder = loopback ? EXPECTED_LOOPBACK : server ? EXPECTED_SERVER : EXPECTED;
	fs.mkdirSync(folder, { recursive: true });
	for (const name of names) {
		const entry = captured.probes?.[name];
		if (!entry || !entry.ok) {
			console.error(`parity: ${name}: not captured (${entry ? entry.error : "missing"})`);
			continue;
		}
		const header = [`# engine: ${entry.engine || captured.engine || "unknown"}`, `# captured: ${captured.date || new Date().toISOString().slice(0, 10)}`];
		fs.writeFileSync(path.join(folder, `${name}.txt`), [...header, ...entry.lines].join("\n") + "\n");
		console.log(`parity: ${name}: ${entry.lines.length} lines`);
	}
	fs.rmSync(scratch, { recursive: true, force: true });
}

function main() {
	const args = process.argv.slice(2);
	const options = { rEngine: defaultREngine(), rInterface: null, diff: false, json: null, capture: false, writeKnown: false, server: false, loopback: false, realAssets: false, batch: true, names: [] };
	for (let index = 0; index < args.length; index++) {
		const arg = args[index];
		if (arg === "--r-engine") options.rEngine = args[++index];
		else if (arg === "--r-interface") options.rInterface = args[++index];
		else if (arg === "--no-batch") options.batch = false;
		else if (arg === "--diff") options.diff = true;
		else if (arg === "--json") options.json = args[++index];
		else if (arg === "--lines") {
			options.lines = args[++index];
			if (!options.lines) throw new Error("--lines needs an output file");
		}
		else if (arg === "--capture") options.capture = true;
		else if (arg === "--write-known") options.writeKnown = true;
		else if (arg === "--server") options.server = true;
		else if (arg === "--loopback") options.loopback = true;
		else if (arg === "--real-assets") options.realAssets = true;
		else if (arg.startsWith("-")) throw new Error(`unknown option ${arg}`);
		else options.names.push(arg);
	}
	if (options.server && options.loopback) throw new Error("--loopback runs both sides; leave out --server");
	if (options.realAssets && (options.loopback || options.rInterface || options.capture || options.writeKnown)) throw new Error("--real-assets runs r-engine's client or server probes, and writes nothing");
	// (--real-assets: the probes that name an id a stand-in is for)
	const ids = standInIds();
	const loadsStandIn = name => ids.some(id => fs.readFileSync(path.join(PROBES, `${name}.luau`), "utf8").includes(id));
	const names = options.names.length ? options.names : options.loopback ? loopbackProbeNames() : probeNames().filter(name => (!options.server || serverProbe(name)) && (!options.realAssets || loadsStandIn(name)));
	if (options.capture) return capture(names, options.server, options.loopback);
	if (!options.rEngine && !options.rInterface) throw new Error("no r-engine: build it (cargo build --release) or pass --r-engine <exe>");
	if (options.rInterface && options.writeKnown) throw new Error("--write-known records r-engine's differences, not r-interface's");
	if (options.rInterface && options.server) throw new Error("--server runs r-engine as a server; r-interface hosts a client");
	if (options.rInterface && options.loopback) throw new Error("--loopback runs r-engine's own loopback");
	// (known.json lists r-engine's differences: through r-interface every line must match)
	const known = options.rInterface ? {} : readKnown(options.server, options.loopback);
	const host = options.rInterface ? "r-interface" : "r-engine";
	const scratch = fs.mkdtempSync(path.join(os.tmpdir(), "r-engine-parity-"));
	// (r-engine's probes go through one process: runBatch; `--no-batch` gives each a process of its own, as r-interface's have.
	// Pass an array rather than an object map so duplicate explicit probe names are preserved and run each time.)
	const batched = options.rInterface || !options.batch
		? null
		: runBatch(options.rEngine, names.map(name => (options.loopback ? rEngineRunLoopback(name, scratch) : rEngineRun(name, scratch, options.server, options.realAssets))));
	const rows = [];
	let failed = 0;
	for (let index = 0; index < names.length; index++) {
		const name = names[index];
		const expected = readExpected(name, options.server, options.loopback);
		const ran = options.rInterface ? runInRInterface(name, options.rInterface, scratch) : batched ? batched[index] : options.loopback ? runInREngineLoopback(name, options.rEngine, scratch) : runInREngine(name, options.rEngine, scratch, options.server, options.realAssets);
		if (!expected) {
			rows.push({ name, status: "no expected output", ran });
			continue;
		}
		const result = compare(name, expected.lines, ran.lines, known);
		const status = ran.errors.length ? "error" : result.unknown.length ? "diff" : result.known.length ? "known" : "pass";
		if (status === "diff" || status === "error") failed++;
		rows.push({ name, status, result, ran, header: expected.header });
	}
	fs.rmSync(scratch, { recursive: true, force: true });
	console.log(`${pad("probe", 22)} ${pad("status", 8)} ${pad("lines", 6)} ${pad("same", 6)} ${pad("known", 6)} ${pad("diff", 6)}`);
	for (const row of rows) {
		const r = row.result;
		console.log(`${pad(row.name, 22)} ${pad(row.status, 8)} ${pad(r ? r.total : "-", 6)} ${pad(r ? r.same : "-", 6)} ${pad(r ? r.known.length : "-", 6)} ${pad(r ? r.unknown.length : "-", 6)}`);
		for (const error of row.ran.errors) console.log(`    error: ${error}`);
		if (r && r.stale.length) console.log(`    known.json entries that now match (remove them): ${r.stale.join(" | ")}`);
		// (on the real asset: a load that failed here, which is why its lines differ)
		if (options.realAssets) for (const message of row.ran.messages.filter(text => text.includes("Failed to load animation"))) console.log(`    ${message}`);
	}
	const totals = rows.reduce((sum, row) => {
		if (row.result) {
			sum.lines += row.result.total;
			sum.same += row.result.same;
			sum.known += row.result.known.length;
			sum.diff += row.result.unknown.length;
		}
		return sum;
	}, { lines: 0, same: 0, known: 0, diff: 0 });
	console.log(`${pad("total", 22)} ${pad(failed ? "FAIL" : "ok", 8)} ${pad(totals.lines, 6)} ${pad(totals.same, 6)} ${pad(totals.known, 6)} ${pad(totals.diff, 6)}`);
	if (options.diff) {
		for (const row of rows) {
			if (!row.result || (!row.result.unknown.length && !row.result.known.length)) continue;
			console.log(`\n--- ${row.name} (expected: real engine, -; ${host}, +)`);
			const { diff } = row.result;
			const expected = readExpected(row.name, options.server, options.loopback).lines;
			for (const [kind, i, j] of diff) {
				if (kind === "-") console.log(`- ${expected[i]}`);
				else if (kind === "+") console.log(`+ ${row.ran.lines[j]}`);
			}
		}
	}
	if (options.writeKnown) {
		// every expected line r-engine does not print, keeping the reason already written for it (probes not run keep theirs)
		const next = Object.fromEntries(Object.entries(known).filter(([name]) => !rows.some(row => row.name === name && row.result)));
		for (const row of rows) {
			if (!row.result) continue;
			const lines = [...row.result.known, ...row.result.unknown];
			if (!lines.length) continue;
			next[row.name] = lines.map(line => {
				const old = (known[row.name] || []).find(entry => line.startsWith(entry.line));
				return { line, why: old ? old.why : "not fixed yet" };
			});
		}
		const sorted = Object.fromEntries(Object.keys(next).sort().map(name => [name, next[name]]));
		const knownFile = options.loopback ? KNOWN_LOOPBACK : options.server ? KNOWN_SERVER : KNOWN;
		fs.writeFileSync(knownFile, JSON.stringify(sorted, null, "\t") + "\n");
		console.log(`parity: wrote ${Object.values(sorted).reduce((sum, list) => sum + list.length, 0)} known differences to ${path.basename(knownFile)}`);
	}
	if (options.lines) {
		fs.writeFileSync(options.lines, JSON.stringify(rows.map(row => [row.name, row.ran.lines, row.ran.errors])));
	}
	if (options.json) {
		fs.writeFileSync(options.json, JSON.stringify(rows.map(row => ({ name: row.name, status: row.status, errors: row.ran.errors, total: row.result?.total, same: row.result?.same, known: row.result?.known, unknown: row.result?.unknown, extra: row.result?.extra })), null, "\t"));
	}
	process.exitCode = failed ? 1 : 0;
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) main();
