import fs from "node:fs";
import fsp from "node:fs/promises";
import path from "node:path";
import { createHash } from "node:crypto";
import { fileURLToPath } from "node:url";
import { dragFreeObserve, heartbeatWait, useRateIncreaseRule, yieldingCalls } from "./birth.mjs";
import { solvers, startupProfile, solverPlace } from "./solver.mjs";

export const here = path.dirname(fileURLToPath(import.meta.url));
// The Studio build the selected solver captures on. `studio` is the truth identity: the build alone for the
// legacy solver, the build plus solver and flag-file pin for another (it keys fixtures, the raw cache and the
// archive). A scenario's studio-version header names the legacy build its truth was written for.
export const legacyBuild = solvers.legacy.build;
export let studioBuild = legacyBuild;
export let studio = studioBuild;
export let solver = solvers.legacy;
export function useSolver(name = "legacy", startup) {
	solver = startupProfile(name, startup);
	studioBuild = solver.build;
	useRateIncreaseRule(solver.name === "nextgen");
	studio = solver.flagFile ? `${studioBuild}+${solver.key}.${solver.flagFile.slice(0, 12)}` : studioBuild;
	return solver;
}
export const digest = text => createHash("sha256").update(text).digest("hex");
const normalize = text => text.indexOf("\r") < 0 ? text : text.replace(/\r\n/g, "\n");
const source = file => normalize(fs.readFileSync(file, "utf8"));
const prelude = source(path.join(here, "prelude.luau"));
const stepWitness = source(path.join(here, "birth-witness.luau"));
export const preludeHash = digest(prelude);

export function cohortRanges(value, firstFrame, frames) {
	if (value === undefined) return [];
	let previous = firstFrame - 1;
	return String(value).split(",").map(token => {
		const match = /^(?:([A-Za-z0-9_.-]+)@)?(\d+)-(\d+)$/.exec(token);
		if (!match) throw new Error("Specify perf-cohorts as first-last or label@first-last, separated by commas");
		const first = Number(match[2]), last = Number(match[3]);
		if (!Number.isSafeInteger(last) || first <= previous || last < first || last > frames)
			throw new Error("Performance cohorts must be ordered, disjoint and inside the timing window");
		previous = last;
		return { label: match[1] ?? token, first, last };
	});
}

export function parseScenario(root, file, rawText) {
	const text = normalize(rawText);
	const name = path.relative(root, file).split(path.sep).join("/").slice(0, -5);
	const header = text.match(/^(?:\s*--[^\n]*\n)*?\s*--\s*physics:\s*([^\n]*)/);
	if (!header) throw new Error(`${name}: missing physics header`);
	const options = Object.fromEntries(header[1].trim().split(/\s+/).map(word => {
		const [key, value] = word.split("=");
		return [key, value ?? true];
	}));
	const frames = Number(options.frames);
	const perfFrom = Number(options["perf-from"] ?? 1);
	const { context } = options;
	if (!Number.isSafeInteger(frames) || frames < 1 || !["client", "server", "loopback"].includes(context))
		throw new Error(`${name}: invalid frames or context`);
	if (!Number.isSafeInteger(perfFrom) || perfFrom < 1 || perfFrom > frames) throw new Error(`${name}: invalid perf-from frame`);
	// studio-version names the build the scene's truth is captured on: the legacy pin (0.747, the default) or NextGen's
	// (0.749), which marks the scene NextGen-only, so a legacy capture refuses it. The header is part of the text either
	// way, so a scene's hash is the hash of the text as written.
	const version = options["studio-version"] ?? "0.747";
	const pin = Object.values(solvers).find(p => p.build === version || p.build.startsWith(version + "."));
	if (!pin) throw new Error(`${name}: requests Studio ${version}; write studio-version=0.747 (legacy, the default) or 0.749 (a NextGen-only scene)`);
	const tags = new Set(String(options.tags || "").split(",").filter(Boolean));
	for (const tag of ["perf", "chaotic"]) if (options[tag]) tags.add(tag);
	const cohorts = cohortRanges(options["perf-cohorts"], perfFrom, frames);
	// clients=2: a loopback scene's session has a second playing client that runs none of the scene (a player the server can
	// hand assemblies to); the first client records as usual.
	const clients = Number(options.clients ?? 1);
	if (![1, 2].includes(clients) || clients === 2 && context !== "loopback") throw new Error(`${name}: clients=2 needs context=loopback`);
	return { name, frames, perfFrom, cohorts, context, tags, hash: digest(text), text, ...(clients === 2 ? { clients } : {}),
		...(pin.name !== "legacy" ? { studioSolver: pin.name } : {}) };
}

export function scenarios() {
	const root = path.join(here, "scenarios");
	const found = [];
	function visit(dir) {
		for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
			const file = path.join(dir, entry.name);
			if (entry.isDirectory()) { visit(file); continue; }
			if (!entry.name.endsWith(".luau")) continue;
			found.push(parseScenario(root, file, fs.readFileSync(file, "utf8")));
		}
	}
	visit(root);
	return found.sort((a, b) => a.name.localeCompare(b.name, "en"));
}

async function listLuauFiles(dir) {
	const entries = await fsp.readdir(dir, { withFileTypes: true });
	const files = [], subdirs = [];
	for (const entry of entries) {
		const full = path.join(dir, entry.name);
		if (entry.isDirectory()) subdirs.push(full);
		else if (entry.name.endsWith(".luau")) files.push(full);
	}
	if (subdirs.length) {
		const nested = await Promise.all(subdirs.map(listLuauFiles));
		for (const list of nested) for (let i = 0; i < list.length; i++) files.push(list[i]);
	}
	return files;
}

async function readScenariosFiles(root, files, concurrency = 32) {
	const out = new Array(files.length);
	let next = 0;
	const workers = Math.min(concurrency, files.length);
	await Promise.all(Array.from({ length: workers }, async () => {
		while (next < files.length) {
			const i = next++;
			const file = files[i];
			const text = await fsp.readFile(file, "utf8");
			out[i] = parseScenario(root, file, text);
		}
	}));
	return out.sort((a, b) => a.name.localeCompare(b.name, "en"));
}

export async function scenariosAsync() {
	const root = path.join(here, "scenarios");
	const files = await listLuauFiles(root);
	return readScenariosFiles(root, files);
}

// Fast synchronous direct lookup for explicit scenario paths or group prefixes (e.g.
// `seed/ball-drop` or `vehicles`), avoiding reading/hashing all ~500 scenario files and
// avoiding libuv async threadpool overhead for 1-scenario / narrow runs.
// Returns null if any requested name needs a full scan (e.g. basename shorthand or error check).
export function scenariosDirect(names) {
	if (!names.length) return null;
	const root = path.join(here, "scenarios");
	const seen = new Set();
	const ordered = [];
	function visitDir(dir, out) {
		for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
			const file = path.join(dir, entry.name);
			if (entry.isDirectory()) visitDir(file, out);
			else if (entry.name.endsWith(".luau")) out.push(parseScenario(root, file, fs.readFileSync(file, "utf8")));
		}
	}
	for (const name of names) {
		if (!name || name.startsWith("/") || name.endsWith("/") || name.includes("\\") || name.includes("..")) return null;
		const rel = name.split("/").join(path.sep);
		const filePath = path.join(root, rel + ".luau");
		const dirPath = path.join(root, rel);
		const hits = [];
		try { hits.push(parseScenario(root, filePath, fs.readFileSync(filePath, "utf8"))); } catch {}
		try { visitDir(dirPath, hits); } catch {}
		if (!hits.length) return null;
		hits.sort((a, b) => a.name.localeCompare(b.name, "en"));
		for (const item of hits) {
			if (!seen.has(item.name)) {
				seen.add(item.name);
				ordered.push(item);
			}
		}
	}
	return ordered;
}

export async function scenariosDirectAsync(names) {
	return scenariosDirect(names);
}

function section(text, side) {
	let part = "both";
	return text.split("\n").map(line => {
		const marker = line.match(/^--- (server|client)\s*$/);
		if (marker) { part = marker[1]; return ""; }
		return part === "both" || part === side ? line : "";
	}).join("\n");
}

// r-engine's name for a clients=2 scene's second player, whose Client entry runs nothing.
export const secondClient = "PhysicsSecondClient";

// One capture session has one number of clients: a second player changes the other scenes' worlds.
export function oneClientCount(items) {
	if (items.some(s => (s.clients ?? 1) !== (items[0].clients ?? 1)))
		throw new Error("Capture clients=2 scenes in a session of their own: a second player changes the other scenes' worlds.");
}

// The same code runs at the same scheduler point in both engines. A session supplies a cleanup
// callback so a loopback server can leave its scene intact until its client has sampled it.
export const factory = `${heartbeatWait}
local makePhysics = (function()\n${prelude}\nend)()
local function runCase(frames, perf, write, firstTimedFrame, setPhase, scenario, onSetup)
	local PH = makePhysics(frames, perf, write, if onSetup and not perf then 1 else firstTimedFrame, setPhase)
	local previous = _G.PH
	_G.PH = PH
	waitHeartbeat()
	local ok, problem = pcall(function()
		local constructors = if onSetup then onSetup(PH) else nil
		scenario(PH, constructors or Instance)
	end)
	PH.close()
	_G.PH = previous
	if not ok then error(problem, 0) end
	PH.flush()
end`;
export function caseFunction(s, side) {
	return `function(write, perf, setPhase, onSetup)\nrunCase(${s.frames}, perf, write, ${s.perfFrom ?? 1}, setPhase, function(PH, Instance)\n${setupYieldReplay(section(s.text, side), s.setupYields)}\nend, onSetup)\nend`;
}

// A birth replay spends the frames the take spent in each part-making Async call (birth.mjs setupYields): every
// `x:SubtractAsync(` or `x.SubtractAsync` in the scene goes through a wrapper that calls the method and then waits
// that call's frames, in call order.
export function setupYieldReplay(text, yields) {
	if (!yields?.some(n => n > 0)) return text;
	const method = new RegExp(String.raw`([A-Za-z_]\w*(?:\.[A-Za-z_]\w*)*)\s*([:.])\s*(${yieldingCalls.join("|")})\b(\s*\(\s*(\)?))?`, "g");
	const calls = text.replace(method, (_, target, access, name, call, empty) => {
		const wrapped = `__PhysicsYielding(${target}.${name})`;
		if (access === ".") return wrapped + (call ?? "");
		if (call == null) return _;
		return `${wrapped}(${target}${empty ? ")" : ", "}`;
	});
	return `local __PhysicsYields, __PhysicsCall = {${yields.join(", ")}}, 0
local function __PhysicsYielding(method)
	return function(...)
		local result = table.pack(method(...))
		__PhysicsCall += 1
		for _ = 1, __PhysicsYields[__PhysicsCall] or 0 do task.wait() end
		return table.unpack(result, 1, result.n)
	end
end
${calls}`;
}

export const loopbackClientStart = 3;

export function rEngineRun(s, scratch, extra = [], repeats = 1, profiled = false, observeSteps = false) {
	const span = s.replayDt?.reduce((total,dt)=>total+dt,(s.setupDt??[]).reduce((total,dt)=>total+dt,1/60)) ?? (s.frames+2)/60;
	const seconds = Math.ceil(span*repeats) + 10;
	const args = ["--roots", path.join(scratch, "empty"), "--seconds", String(seconds), "--run-context", s.context, ...extra];
	// (each side shows a body the other side owns late, as Studio's interpolation buffer does)
	if (s.context === "loopback") args.push("--receive-buffer");
	// (the second client of a clients=2 scene: a roster's second player, named so its Client entry knows to run nothing)
	if (s.clients === 2) args.push("--client-profile", `[{},{"identity":{"name":"${secondClient}"}}]`);
	if (solver.key && solver.key !== solver.name) {
		const place = path.join(scratch, solver.key + ".rbxlx");
		if (!fs.existsSync(place)) fs.writeFileSync(place, solverPlace(source(path.join(here, "empty.rbxlx")), solver));
		args.push("--snapshot", place);
		if (solver.startup.radius != null) args.push("--streaming", String(solver.startup.radius));
	} else if (solver.name === "nextgen") args.push("--physics-solver", solver.name);
	function body(side) {
		const paired = s.context === "loopback";
		const writer = paired ? `function(value) print((string.gsub("${side}> " .. value, "\\n", "\\n${side}> "))) end` : "print";
		const phase = profiled === "timing"
			? `function(on, frame) if not on and (frame == ${s.perfFrom} or frame == ${s.frames}) then print("PH-FRAME " .. frame) end end`
			: profiled ? `function(on) Context.ProfilePhase(if on then "physics-${side}" else "outside-window") end` : "nil";
		const output = profiled === "timing" && s.cohorts?.length ? 'function(block) for line in string.gmatch(block, "[^\\n]+") do if string.match(line, "^n%d+ ") then print("PH-NOTE " .. line) end end end' : profiled ? "function() end" : writer;
		const start = `local write = ${output}\nlocal scenario = ${caseFunction(s, side)}\n`;
		if (!observeSteps) return start + `scenario(write, false, ${phase})`;
		return start + `local witness, release, constructors
scenario(write, false, nil, function(PH)
	witness, release, constructors = startBirthWitness(PH, ${s.frames}, ${Boolean(s.birthOnly)}, ${Number.isFinite(s.witnessHeight) ? s.witnessHeight : "nil"}, nil, ${Boolean(s.independentClock)})
	return constructors
end)
waitHeartbeat()
release()
local payload = game:GetService("HttpService"):JSONEncode(witness)
for i = 1, #payload, 4096 do print("PH-STEP ${side} " .. string.sub(payload, i, i + 4095)) end`;
	}
	// Match the capture place before a loopback client joins and before the harness's first yield.
	const bootstrap = (s.context === "client" ? "" : "if game:GetService(\"RunService\"):IsServer() then game:GetService(\"Players\").CharacterAutoLoads = false end\n") + factory + (observeSteps ? "\n" + (solver.startup?.fluid != null ? dragFreeObserve(stepWitness) : stepWitness) : "");
	let text;
	if (s.context === "loopback") {
		// The last side to finish prints @done. The server and client have distinct Lua globals.
		// The capture's client case is a separate job that starts after the server's: its PH clock starts
		// loopbackClientStart frames after the server's (Studio 0.749, OWNERSHIP-O: every server change reached the client
		// at server frame -3 in its own frames, 13 of 13 steps in both takes). r-engine starts both cases on one frame, so the
		// client case waits that many frames first.
		text = `${bootstrap}\nreturn {\nServer = function(Context)\n${body("server")}\nlocal marker = Instance.new("Folder")\nmarker.Name = "__PhysicsServerDone"\nmarker.Parent = game:GetService("ReplicatedStorage")\nend,\nClient = function(Context)\n${s.clients === 2 ? `if game:GetService("Players").LocalPlayer.Name == "${secondClient}" then return end\n` : ""}for _ = 1, ${loopbackClientStart} do game:GetService("RunService").Heartbeat:Wait() end\n${body("client")}\ngame:GetService("ReplicatedStorage"):WaitForChild("__PhysicsServerDone")\nprint("@done")\nend,\n}`;
	} else {
		if (repeats === 1) text = `${bootstrap}\nreturn function(Context)\n${body(s.context)}\nprint("@done")\nend`;
		else {
			const cleanup = source(path.join(here, "scene-cleanup.luau"));
			text = `${bootstrap}\n${cleanup}\nreturn function(Context)\nlocal scenario = ${caseFunction(s, s.context)}\nlocal function phase(on) Context.ProfilePhase(if on then "physics-${s.context}" else "outside-window") end\nfor _ = 1, ${repeats} do\nlocal clean = sceneCleanup()\nscenario(function() end, false, phase)\nclean()\nend\nprint("@done")\nend`;
		}
	}
	return { harness: path.join(scratch, s.name.replaceAll("/", "_") + ".luau"), text, seconds, args };
}
