// One headless play session per capture. The server dispatches only the scenario functions compiled
// into its boot script. The client requests completed trace pages after the last physics sample.
import fs from "node:fs";
import path from "node:path";
import { spawn, spawnSync } from "node:child_process";
import { createInterface } from "node:readline";
import { once } from "node:events";
import { randomUUID } from "node:crypto";
import os from "node:os";
import { StringDecoder } from "node:string_decoder";
import { here, studio, studioBuild, solver, useSolver, preludeHash, digest, factory, caseFunction, parseScenario, scenarios } from "./scenario.mjs";
import { checkFlagCacheReads, checkSolverPlace, checkWitness, flagCacheReads, pinnedFlagFile, solverPlace, solverWitness } from "./solver.mjs";
import { frameCadence, parseTrace, quantities } from "./trace.mjs";
import { dragFreeObserve } from "./birth.mjs";
export { dragFreeObserve };
import { collectBodyPages } from "./body-history.mjs";
import { readPeFileVersion } from "./pe-version.mjs";
import { followFrameClock, frameClockFailure, nativeJobTimeout, recoverTimeouts } from "./capture-recovery.mjs";
import { birthMeasurement, heartbeatWait, isFrameDelta, stepMeasurement, timeResidue } from "./birth.mjs";
import { atomic, cacheDirectory, cachedResidueSessions } from "./truth.mjs";
import { HARNESS_ENV, HARNESS_FOLDER } from "./harness.mjs";
import {
	captureCacheDirectory,
	captureCacheOff,
	captureKey,
	existingTruthSessionIds,
	fileDigestCached,
	normalizeFlagOverrides,
	openCaptureCache,
	simBinaryDigest,
} from "./capture-cache.mjs";

const cleanup = fs.readFileSync(path.join(here, "scene-cleanup.luau"), "utf8");
const birthScript = ["body-history.luau", "birth-witness.luau"].map(file => fs.readFileSync(path.join(here, file), "utf8")).join("\n");
const literal = JSON.stringify;
const remoteName = "__PhysicsCapture";

// A translating, falling body measures how much physics ran inside each reported frame.
// The same witness runs on a playing server and a locally created client assembly. Under a --fluid-forces profile
// the harness's own bodies are built drag-free: air drag would slow the witness (x steps of 0.09999 instead of 0.1)
// and the frame clock would be rejected (COVERAGE-O, 2026-12-04).
const dragFree = () => solver.startup?.fluid != null;
const observed = () => dragFree() ? dragFreeObserve(observe) : observe;
const clockWitness = () => `local function clockWitness()
	local rs = game:GetService("RunService")
	local _, gameTime = waitHeartbeat()
	local startTime = gameTime
	local body = Instance.new("Part")
	body.Name = "__PhysicsClockWitness"
	body.CanCollide = false${dragFree() ? "\n\tbody.EnableFluidForces = false" : ""}
	body.Position = Vector3.new(0, 100, 0)
	body.Parent = workspace
	if rs:IsServer() then body:SetNetworkOwner(nil) end
	body.AssemblyLinearVelocity = Vector3.new(6, 3, 0)
	local frames = {}
	for i = 1, 16 do
		local dt = rs.PostSimulation:Wait()
		local x, y, vy = body.Position.X, body.Position.Y, body.AssemblyLinearVelocity.Y
		local beat
		beat, gameTime = waitHeartbeat(gameTime)
		frames[i] = { dt, beat, x, y, vy, gameTime }
	end
	body:Destroy()
	return { gravity = workspace.Gravity, startTime = startTime, frames = frames }
end`;

// The native session remembers every tag. Its protocol allows up to 40 ASCII bytes.
let clockRequestIndex = 0;
function requestScale(value) {
	return `local root = game:FindFirstChild("${HARNESS_FOLDER}")
if not root then
	root = Instance.new("Folder")
	root.Name = "${HARNESS_FOLDER}"
	root.Parent = game
end
local request = Instance.new("Folder")
request.Name = "SCALE\\tph-${++clockRequestIndex}\\t${value}"
request.Parent = root
while string.sub(request.Name, 1, 6) == "SCALE\\t" do task.wait() end
local reply = request.Name
request:Destroy()
return reply`;
}

export function witnessSteps(result) {
	const stats = { intervals: 0, fixed: 0, longest: 0, wrongDisplacement: 0 };
	if (!result || !(result.gravity > 0) || result.frames?.length !== 16) return stats;
	if (result.startTime !== undefined && (!Number.isFinite(result.startTime) ||
		!result.frames.every((row, i) => Number.isFinite(row[5]) && row[5] > (i ? result.frames[i - 1][5] : result.startTime)))) return stats;
	let run = 0;
	for (const [i, [dt, beat, x, y, vy]] of result.frames.slice(3).entries()) {
		const previous = result.frames[i + 2];
		stats.intervals++;
		const regular = isFrameDelta(dt) && isFrameDelta(beat) && [x, y, vy].every(Number.isFinite);
		const motion = Math.abs(x - previous[2] - 6 / 60) < 2e-6 && Math.abs(vy - previous[4] + result.gravity / 60) < 2e-4;
		if (regular && motion) {
			stats.fixed++;
			stats.longest = Math.max(stats.longest, ++run);
		} else {
			run = 0;
			if (regular) stats.wrongDisplacement++;
		}
	}
	return stats;
}

// Subtract free translation from each Y increment. For equal changes in velocity this
// distinguishes four short gravity integrations from one long integration.
export function gravityOffsets(result) {
	const drops = [];
	for (let i = 3; i < (result?.frames?.length ?? 0); i++) {
		const [, , x, y, vy] = result.frames[i], previous = result.frames[i - 1];
		if (Math.abs(x - previous[2] - 6 / 60) < 2e-6 && Math.abs(vy - previous[4] + result.gravity / 60) < 2e-4)
			drops.push(y - previous[3] - previous[4] / 60);
	}
	return drops;
}

export function sameGravitySteps(normal, fixed) {
	const control = gravityOffsets(normal), actual = gravityOffsets(fixed);
	// Four float32 ULPs at a height of 100 studs cover subtraction of two rounded poses.
	return control.length >= 3 && actual.length >= 3 &&
		actual.every(step => control.some(reference => Math.abs(reference - step) <= 0.000031));
}

export function seedClockComparison(frames, normal, fixed) {
	// This seed flies along +X at 6 studs/s. Equal X identifies the same elapsed physics time.
	const rows = t => parseTrace(t.sides.client, frames).items.get("Cube").rows;
	const byX = new Map([...rows(fixed)].map(([f,v]) => [v[0], { f, v }]));
	const common = new Set(), differences = [];
	let sameFrame = 0;
	for (const [f, row] of rows(normal)) {
		const reference = byX.get(row[0]);
		if (!f || !reference?.f) continue;
		common.add(row[0]);
		if (f === reference.f) sameFrame++;
		const fields = quantities.f.filter((_, i) => row[i] !== reference.v[i]);
		if (fields.length) differences.push({ normalFrame: f, fixedFrame: reference.f, fields });
	}
	return { distinctTimes: common.size, sameFrame, differences };
}

// A starved engine that is more than four frames of physics behind when SCALE -1 is served catches up with one
// capped step and then steps 5, 3, 4 times a frame (the same total) for up to 21 frames (measured
// 2026-12-04). Nothing is measured until the frame clock has run this many frames after the reply.
export const settleFrames = 24;
export const settleScript = `local rs = game:GetService("RunService")
local start = workspace.DistributedGameTime
while workspace.DistributedGameTime - start < ${settleFrames} / 60 - 1e-6 do rs.Heartbeat:Wait() end
return string.format("%.17g", workspace.DistributedGameTime - start)`;

export async function selectClock(sim, clients, scratch, calibration) {
	const evidence = { clock: "unselected", lockstep: true };
	const seed = calibration && scenarios().find(s => s.name === "seed/spinning-cube");
	const standalone = heartbeatWait + "\n" + clockWitness() + "\nreturn clockWitness()";
	const probe = () => Promise.all(Array.from({ length: clients }, (_, i) => sim.run(i + 1, standalone, 30)));
	const serverProbe = () => sim.run(1, clients ? serverCall("clock") : standalone, 30);
	try {
		if (calibration) {
			const before = cpuTimes();
			evidence.normalClients = await probe();
			evidence.normalServer = await serverProbe();
			if (seed) evidence.seed = { name: seed.name, hash: seed.hash, normal: await take(sim, 1, seed, false) };
			evidence.normalIdlePercent = percentIdle(before);
		}
		evidence.reply = await sim.run(1, requestScale(-1), 15);
		if (!String(evidence.reply).startsWith("DONE\t")) throw new Error("SCALE returned " + evidence.reply);
		evidence.settledSeconds = Number(await sim.run(1, settleScript, 30));
		if (!(evidence.settledSeconds >= settleFrames / 60 - 1e-6)) throw new Error("the frame clock did not run " + settleFrames + " frames after SCALE");
		const fixedStart = calibration && cpuTimes();
		evidence.clients = await probe();
		evidence.server = await serverProbe();
		if (seed) {
			evidence.seed.frame = await take(sim, 1, seed, false);
			evidence.seed.comparison = seedClockComparison(seed.frames, evidence.seed.normal, evidence.seed.frame);
		}
		if (calibration) evidence.frameIdlePercent = percentIdle(fixedStart);
		const normal = calibration ? [...evidence.normalClients, evidence.normalServer] : [];
		evidence.roles = {};
		for (const [i, role] of [...evidence.clients, ...(evidence.server ? [evidence.server] : [])].entries()) {
			const name = i < clients ? "client " + (i + 1) : "server";
			const stats = witnessSteps(role);
			evidence.roles[name] = stats;
			if (stats.fixed !== 13 || stats.wrongDisplacement)
				stats.problem = name + " reproduced " + stats.fixed + "/" + stats.intervals + " fixed physical intervals, with " + stats.wrongDisplacement + " incorrect displacements";
			if (calibration) stats.sameGravitySteps = sameGravitySteps(normal[i], role);
			if (calibration && !stats.sameGravitySteps)
				stats.problem ??= name + " free-flight substeps differ from the normal-clock control or the control lacked three 1/60 s physics intervals";
			if (stats.problem) throw new Error(stats.problem);
		}
		evidence.clock = "frame";
	} catch (error) {
		if (error.sessionLost) throw error;
		evidence.reason = String(error.message).replace(/\s+/g, " ").trim();
		fs.writeFileSync(path.join(scratch, "clock.json"), JSON.stringify(evidence));
		throw new Error("Frame clock rejected: " + evidence.reason + ". Check the simulator supports --frame-clock on every role, then retry capture.");
	}
	fs.writeFileSync(path.join(scratch, "clock.json"), JSON.stringify(evidence));
	return evidence;
}

function cpuTimes() {
	return os.cpus().reduce((sum, { times }) => [sum[0] + times.idle, sum[1] + Object.values(times).reduce((a,b) => a + b, 0)], [0,0]);
}

function percentIdle(before) {
	const after = cpuTimes();
	return 100 * (after[0] - before[0]) / (after[1] - before[1]);
}

// The quantum accumulated by PostSimulation and elapsed host time are separate measurements.
// The PH callback identifies its last frame even if the scenario yields during setup or teardown.
const observe = `${birthScript}
-- A long scene's birth witness outgrows one job result (256 KiB): its per-frame sample strings go back in
-- 64 KiB pages, cut from the string as is, and the capture joins them before reading the witness.
local function pageBirth(birth)
	local pages, paged = {}, {}
	local function cut(holder, key, field)
		local text = holder and holder[key]
		if type(text) ~= "string" or #text <= 65536 then return end
		holder[key] = nil
		local first = #pages + 1
		for i = 1, #text, 65536 do table.insert(pages, string.sub(text, i, i + 65535)) end
		table.insert(paged, { field = field, first = first, count = #pages - first + 1 })
	end
	if birth then
		cut(birth, "samples", "samples")
		cut(birth.controlReadings, "samples", "controlReadings.samples")
	end
	return (if #paged > 0 then paged else nil), pages
end
local function observeCase(scenario, write, timed, frames, wantBirth)
	local rs = game:GetService("RunService")
	local index, last, previous = 0, nil, nil
	local dt, wall = {}, {}
	local before = rs.PreSimulation:Connect(function() index += 1 end)
	local pendingPost
	local after = rs.PostSimulation:Connect(function(delta)
		local now = os.clock()
		dt[index] = delta
		if pendingPost and pendingPost[1] == index then
			print(string.format("%s %.9g", pendingPost[2], delta))
			pendingPost = nil
		end
		wall[index] = if previous then now - previous else 0
		previous = now
	end)
	local birth, release, constructors, sampleBodies
	local function setup(PH)
		birth, release, constructors, sampleBodies = startBirthWitness(PH, frames, false, nil, write, wantBirth == "independent")
		return constructors
	end
	local ok, problem = pcall(scenario, write, timed, function(on, frame)
		-- capture --solver-trace: frame markers in the same log as Studio's solver trace, with the game time and
		-- (POST) that step's PostSimulation delta. Whichever of this callback and the PostSimulation listener runs
		-- second prints the POST line, so the delta is always the one of this PH.
		local tag = shared.__PhysicsTraceTag
		if tag then
			local marker = string.format("PHX %s %s %d %.17g", tag, if on then "PRE" else "POST", frame, workspace.DistributedGameTime)
			if on then print(marker)
			elseif dt[index] then print(string.format("%s %.9g", marker, dt[index]))
			else pendingPost = { index, marker } end
		end
		if not on and sampleBodies then sampleBodies(frame) end
		if not on and frame == frames then last = index end
	end, if wantBirth then setup else nil)
	if ok then waitHeartbeat() end
	before:Disconnect()
	after:Disconnect()
	if release then release() end
	if not ok then error(problem, 0) end
	assert(last and last >= frames, "missing final capture clock")
	local pairs = table.create(frames)
	for f = 1, frames do
		local i = last - frames + f
		assert(dt[i] and wall[i], "missing PostSimulation clock")
		pairs[f] = string.format("%.9g,%.9g", dt[i], wall[i])
	end
	return table.concat(pairs, " "), birth
end`;

function serverScript(items, timing, wantBirth) {
	const entries = items.filter(s => s.context !== "client").map(s => `cases[${literal(s.name)}] = { ${caseFunction(s, "server")}, ${timing}, ${s.frames} }`);
	return `${factory}
${observed()}
${clockWitness()}
${solverWitness(dragFree())}
${cleanup}
local cases = {}
${entries.join("\n")}
local active = nil
local remote = Instance.new("RemoteFunction")
remote.Name = "${remoteName}"
remote.OnServerInvoke = function(player, action, arg)
	if action == "clock" then return clockWitness() end
	if action == "solver" then return solverWitness() end
	if action == "begin" then
		assert(not active, "previous server case still active")
		local scenario = assert(cases[arg], "unknown case")
		local record = { chunks = {}, cleanup = sceneCleanup(), player = player }
		active = record
		task.spawn(function()
			local ok, result, birth = pcall(observeCase, scenario[1], function(chunk) table.insert(record.chunks, chunk) end, scenario[2], scenario[3], ${JSON.stringify(wantBirth || false)})
			if ok then
				record.cadence, record.birth = result, birth
				record.birthPaged, record.birthPages = pageBirth(birth)
			else record.error = tostring(result) end
			record.done = true
		end)
		return true
	end
	local record = assert(active)
	assert(record.player == player)
	if action == "finish" then
		while not record.done do task.wait() end
		return { count = #record.chunks, problem = record.error, studio = version(), cadence = record.cadence, birth = record.birth,
			birthPaged = record.birthPaged, head = table.concat(record.chunks, "\\n", 1, math.min(12, #record.chunks)) }
	elseif action == "birthPage" then
		return record.birthPages[arg]
	elseif action == "page" then
		return table.concat(record.chunks, "\\n", arg, math.min(arg + 11, #record.chunks))
	elseif action == "close" then
		record.cleanup()
		active = nil
		return true
	end
	error("unknown action")
end
remote.Parent = game:GetService("ReplicatedStorage")`;
}

// Studio's solver trace (spec: the engine's own solver trace). The flags are switched on inside the take's own job,
// so no extra job shifts the creation residue, and off again before the job returns.
export const traceFlags = ["DFFlagDebugSimPrimalConvergenceLogging", "DFFlagDebugSimPrimalObjectiveLogging"];
// Probe groups keep Studio's solver trace with their truth by default (PLAN-SCALE §2), from one extra take per scene
// in a traced session of its own after the truth is published (run.mjs traceProbeTakes). Truth sessions never trace.
export const solverTraceScene = s => s.context === "server" && /^(measure-[^/]+|solver-probes|fuzz-reduce-[^/]+)\//.test(s.name);
const traceSwitch = on => traceFlags.map(flag => `setfflag("${flag}", "${on ? "True" : "False"}")`).join("\n");
// The flags as Studio reads them back once switched on: "PHX <tag> ARMED <value> <value>", so a take whose trace stays
// empty tells a switch that did not take from a take Studio solved nothing for.
const traceArmed = tag => `do\n\tlocal armed = {}\n\tfor _, flag in ${"{" + traceFlags.map(flag => literal(flag)).join(", ") + "}"} do\n` +
	`\t\tlocal ok, value = pcall(getfflag, flag)\n\t\ttable.insert(armed, if ok then tostring(value) else "unreadable")\n\tend\n` +
	`\tprint(${literal("PHX " + tag + " ARMED ")} .. table.concat(armed, " "))\nend\n`;

function localJob(s, timing, wantBirth, side = "client", traceTag = null) {
	const traceOn = traceTag ? `shared.__PhysicsTraceTag = ${literal(traceTag)}\n${traceSwitch(true)}\n${traceArmed(traceTag)}print(${literal("PHX " + traceTag + " BEGIN")})\n` : "";
	const traceOff = traceTag ? `${traceSwitch(false)}\nprint(${literal("PHX " + traceTag + " END")})\nshared.__PhysicsTraceTag = nil\n` : "";
	return `${factory}
${observed()}
${cleanup}
local clean = sceneCleanup()
local chunks = {}
shared.__PhysicsChunks = chunks
local scenario = ${caseFunction(s, side)}
${traceOn}local ok, result, birth = pcall(observeCase, scenario, function(chunk) table.insert(chunks, chunk) end, ${timing}, ${s.frames}, ${JSON.stringify(wantBirth || false)})
${traceOff}clean()
if not ok then error(result, 0) end
local birthPaged, birthPages = pageBirth(birth)
shared.__PhysicsBirthPages = birthPages
return { count = #chunks, studio = version(), cadence = result, birth = birth, birthPaged = birthPaged, head = table.concat(chunks, "\\n", 1, math.min(12, #chunks)) }`;
}

const serverCall = (action, arg) => `return game:GetService("ReplicatedStorage"):WaitForChild("${remoteName}", 20):InvokeServer("${action}", ${arg == null ? "nil" : literal(arg)})`;
const birthPage = index => `return shared.__PhysicsBirthPages[${index}]`;
const page = start => `local a = shared.__PhysicsChunks\nreturn table.concat(a, "\\n", ${start}, math.min(${start + 11}, #a))`;

function deferred() {
	let resolve, reject;
	const promise = new Promise((ok, fail) => { resolve = ok; reject = fail; });
	return { promise, resolve, reject };
}

export function session(exe, args, sharedDirectory) {
	const child = spawn(exe, args, { stdio: ["pipe", "pipe", "inherit"], windowsHide: true });
	const ready = deferred();
	const jobs = new Map();
	const ended = once(child, "close");
	let stopped;
	let failed;
	let transportLoss, clockLoss, monitor;
	function fail(problem) {
		problem.sessionLost = true;
		failed = problem;
		ready.reject(problem);
		for (const job of jobs.values()) job.reject(problem);
		jobs.clear();
	}
	child.on("error", fail);
	child.stdin.on("error", fail);
	child.on("close", code => {
		clearInterval(monitor);
		fail(new Error(`sim ended (${code}): ${JSON.stringify(stopped ?? {})}`));
	});
	const check = sharedDirectory ? followFrameClock(path.join(sharedDirectory, "frames.csv")) : null;
	function clockFailure() {
		if (!check || failed) return failed ?? null;
		let failure;
		try { failure = check(); } catch (error) { failure = error; }
		if (!failure) return null;
		clearInterval(monitor);
		if (failure.clockLost) clockLoss = failure;
		fail(failure);
		// Native STOP cancels the running job; EOF by itself waits for that job.
		if (!child.stdin.destroyed && !child.stdin.writableEnded) child.stdin.write('{"stop":true}\n');
		return failure;
	}
	if (check) monitor = setInterval(clockFailure, 1000).unref();
	const lines = createInterface({ input: child.stdout });
	lines.on("line", line => {
		let event;
		try { event = JSON.parse(line); } catch { process.stderr.write(line + "\n"); return; }
		if (event.type === "ready") { ready.resolve(); return; }
		if (event.type === "stopped") { stopped = event; return; }
		const job = jobs.get(event.client || 1);
		if (!job || !["completed", "error", "timeout", "cancelled", "transport_error"].includes(event.type)) return;
		if (event.type === "timeout") { fail(new Error(event.message || "Studio job exceeded its wall-clock deadline")); return; }
		if (event.type === "transport_error" && /stream closed before a terminal result/i.test(event.message || event.error || "")) {
			transportLoss = Object.assign(new Error(event.message || event.error), { transportLost: true });
			fail(transportLoss);
			return;
		}
		jobs.delete(event.client || 1);
		if (event.type === "completed") job.resolve(event.value);
		else job.reject(new Error(event.message || event.error || JSON.stringify(event)));
	});
	return {
		ready: ready.promise,
		get transportLoss() { return transportLoss; },
		// Reads the leader's frame log to its end now: a lockstep_late or clock_overrun line means the frames of
		// whatever ran were not held, so the caller drops it (the 1 s monitor alone could let a take finish first).
		checkClock() {
			const failure = clockFailure();
			if (failure) throw failure;
		},
		async run(client, job, seconds = 90) {
			if (failed) throw failed;
			if (jobs.has(client)) throw new Error("client already busy");
			const done = deferred();
			jobs.set(client, done);
			child.stdin.write(JSON.stringify({ client, job, timeoutSeconds: sharedDirectory ? 300 : Math.min(300, seconds) }) + "\n");
			return done.promise;
		},
		async close() {
			clearInterval(monitor);
			child.stdin.end();
			const [code] = await ended;
			if (clockLoss) throw clockLoss;
			if (code !== 0 || !stopped?.success) throw new Error(`unclean sim shutdown (${code}): ${JSON.stringify(stopped)}`);
		},
	};
}

// Puts a long birth witness's paged sample strings back where the Lua side cut them from.
export async function joinBirthPages(info, fetchPage) {
	if (!info.birth || !Array.isArray(info.birthPaged)) throw new Error("paged birth witness without a witness");
	for (const { field, first, count } of info.birthPaged) {
		const parts = [];
		for (let i = first; i < first + count; i++) {
			const part = await fetchPage(i);
			if (typeof part !== "string") throw new Error(`missing birth witness page ${i}`);
			parts.push(part);
		}
		const keys = field.split("."), last = keys.pop();
		const holder = keys.reduce((o, k) => o?.[k], info.birth);
		if (!holder || typeof holder !== "object" || last in holder) throw new Error(`birth witness page target ${field}`);
		holder[last] = parts.join("");
	}
	delete info.birthPaged;
}

// Include rejected attempts in process history: they warmed the same Studio session.
const sessionSources = new WeakMap();
async function take(sim, client, s, timing, wantBirth = false, serverOnly = false, traceTag = null, traceLong = Boolean(traceTag)) {
	const order = {};
	const session = sessionSources.get(sim) ?? {};
	if (solver.name === "nextgen") {
		sessionSources.set(sim, session);
		for (const side of s.context === "loopback" ? ["client","server"] : [s.context]) {
			const history = session[side] ??= [];
			order[side] = {ordinal:history.length, previousSource:history.at(-1) ?? null};
			history.push(null);
		}
	}
	const records = {}, cadence = {}, birth = {};
	const hasServer = s.context !== "client" && !serverOnly;
	const seconds = timing || traceLong || s.tags.has("perf") ? 300 : Math.max(45, Math.ceil(s.frames / 30) + 35);
	if (hasServer) await sim.run(client, serverCall("begin", s.name));
	try {
		for (const side of s.context === "loopback" ? ["client", "server"] : [s.context]) {
			const remote = side === "server" && hasServer;
			const info = await sim.run(client, remote ? serverCall("finish") : localJob(s, timing, wantBirth, side, traceTag), seconds);
			if (!info || (info.studio !== "?" && info.studio !== studioBuild) || info.problem || !Number.isSafeInteger(info.count) || info.count < 1)
				throw new Error(`invalid ${side} capture (version ${info?.studio}, pages ${info?.count}): ${info?.problem || "check the running build and PH.run()"}`);
			if (typeof info.head !== "string") throw new Error("missing first trace page");
			if (order[side]) session[side][order[side].ordinal] = s.hash;
			cadence[side] = frameCadence(info.cadence, s.frames);
			if (wantBirth && info.birthPaged) await joinBirthPages(info, index => sim.run(client, remote ? serverCall("birthPage", index) : birthPage(index)));
			if (wantBirth) {
				birthMeasurement(info.birth);
				stepMeasurement(info.birth, s.frames, cadence[side].dt);
				if (Math.abs(info.birth.dt - cadence[side].dt[0]) > 1e-7) throw new Error("Birth witness and PH1 have different PostSimulation deltas.");
				birth[side] = info.birth;
			}
			const chunks = [info.head];
			for (let i = 13; i <= info.count; i += 12) {
				const chunk = await sim.run(client, remote ? serverCall("page", i) : page(i));
				if (typeof chunk !== "string") throw new Error("missing trace page");
				chunks.push(chunk);
			}
			if (wantBirth) {
				const {history,trace} = collectBodyPages(chunks.join("\n").split("\n"), info.birth.bodyStates, s.frames);
				birth[side].bodyStates = history;
				records[side] = trace.join("\n");
			} else records[side] = chunks.join("\n");
		}
		return { sides: records, cadence, ...(Object.keys(order).length ? { order } : {}), ...(wantBirth ? { birth } : {}) };
	} finally {
		if (hasServer) await sim.run(client, serverCall("close"));
	}
}

function ancestorFile(make) {
	for (let dir = here; ; dir = path.dirname(dir)) {
		const candidates = make(dir);
		for (const file of candidates) if (fs.existsSync(file)) return file;
		if (dir === path.dirname(dir)) return null;
	}
}

export function attestStudio(exe) {
	const embedded = readPeFileVersion(exe);
	if (embedded) {
		if (embedded !== studioBuild) throw new Error(`Selected Studio is ${embedded}; select the simulator copy of ${studioBuild}`);
		return;
	}
	if (process.platform !== "win32") throw new Error(`Cannot read the Studio version resource in ${exe}. Select the simulator executable for ${studioBuild}.`);
	const command = "[Diagnostics.FileVersionInfo]::GetVersionInfo($env:R_ENGINE_PHYSICS_CHECK_STUDIO).FileVersion";
	const failures = [];
	for (const timeout of [20_000, 60_000]) {
		const read = spawnSync("powershell.exe", ["-NoProfile", "-NonInteractive", "-Command", command], {
			env: { ...process.env, R_ENGINE_PHYSICS_CHECK_STUDIO: path.resolve(exe) }, windowsHide: true, encoding: "utf8", timeout,
		});
		const actual = (read.stdout || "").trim().split(/\s*[,\.]\s*/).join(".");
		if (read.status === 0 && actual) {
			if (actual !== studioBuild) throw new Error(`Selected Studio is ${actual}; select the simulator copy of ${studioBuild}`);
			return;
		}
		const detail = read.error?.code || read.stderr?.trim() || (read.status === 0 ? "empty FileVersion" : "exit " + read.status);
		failures.push(`${timeout / 1000}s: ${detail}`);
		if (read.error?.code !== "ETIMEDOUT" && (read.status !== 0 || actual)) break;
	}
	throw new Error(`Could not read the Studio FileVersion in ${exe} (${failures.join(", ")}). Check the selected executable and retry capture.`);
}

export function attestedSession(scratch, selectedExe, report = path.join(scratch, "session", "native-result.json"), allowTimeout = false) {
	const native = JSON.parse(fs.readFileSync(report, "utf8"));
	const actual = String(native.studioVersion).split(/\s*[,\.]\s*/).join(".");
	if ((!native.success && !(allowTimeout && nativeJobTimeout(native))) || !native.sessionId || actual !== studioBuild || (selectedExe && fs.realpathSync(native.studioExe) !== fs.realpathSync(selectedExe)))
		throw new Error(`Studio ${actual} supplied the capture; run the pinned simulator Studio ${studioBuild}`);
	if (!selectedExe) attestStudio(native.studioExe);
	// Every role must have applied the pinned flag file; a legacy capture records what it read.
	native.flagCache = solver.flagFile ? checkFlagCacheReads(native, solver) : flagCacheReads(native);
	const evidenceFile = path.join(scratch, "clock.json");
	if (fs.existsSync(evidenceFile)) {
		const evidence = JSON.parse(fs.readFileSync(evidenceFile, "utf8"));
		if (evidence.lockstep && evidence.clock === "frame") {
			const log = path.join(path.dirname(report), "frames.csv");
			const frames = fs.readFileSync(log, "utf8");
			const failure = frameClockFailure(frames);
			if (failure) throw failure;
			if (!frames.trim())
				throw new Error("The shared frame clock reported incomplete or missed ticks. Retake the motion in a healthy session.");
			const checks = { leaderFrameLogSha256: digest(frames), bytes: Buffer.byteLength(frames) };
			if (native.success && native.requestedClients > 0) {
				const serverLog = fs.readFileSync(native.server.logPath, "utf8");
				const acknowledgements = [...serverLog.matchAll(/frame_clock_lockstep\s+waits=(\d+)\s+late=(\d+)/gi)];
				if (!acknowledgements.some(m => Number(m[1]) > 0) || acknowledgements.some(m => Number(m[2]) !== 0))
					throw new Error("The following server did not confirm healthy frame acknowledgements. Retake the motion in a healthy session.");
				checks.serverAcknowledged = Math.max(...acknowledgements.map(m => Number(m[1])));
			}
			native.clockChecks = checks;
		}
	}
	return native;
}

function resolveCaptureBinaries() {
	let exe = process.env.R_ENGINE_PHYSICS_SIM, studioExe = process.env.R_ENGINE_PHYSICS_STUDIO;
	return { exe, studioExe };
}

function capturePreludeDigest() {
	return digest(JSON.stringify([
		preludeHash,
		cleanup,
		birthScript,
		observed(),
		factory,
		clockWitness(),
		solverWitness(dragFree()),
		traceFlags,
	]));
}

function resolveCaptureKeyEnv(manifest, items, { exe, studioExe, flags }) {
	const studioExeSha256 = fileDigestCached(studioExe);
	const simExeSha256 = simBinaryDigest(exe);
	if (!studioExeSha256 || !simExeSha256) return null;
	const flagFileSha256 = solver.flagFile ? (flags?.file ? fileDigestCached(flags.file) : null) : null;
	if (solver.flagFile && !flagFileSha256) return null;
	const overrides = [
		...normalizeFlagOverrides(flags?.overrides),
		...(flags ? [] : normalizeFlagOverrides(process.env[`${HARNESS_ENV}_FLAG_OVERRIDES`])),
		...(manifest.trace ? [`${HARNESS_ENV}_FAST_LOG=1`, ...traceFlags.map(f => `${f}=True`)] : []),
	];
	const serverOnly = !manifest.timing && !manifest.calibration && items.length > 0 && items.every(s => s.context === "server");
	const clients = serverOnly ? 0 : Math.max(1, ...items.map(s => s.clients ?? 1));
	return {
		studioExeSha256,
		simExeSha256,
		flagFileSha256,
		flagOverrides: overrides,
		preludeHash: capturePreludeDigest(),
		clients,
		kind: manifest.trace ? "solver-trace" : "physics-raw",
		mode: manifest.trace ? "solver-trace" : "trace",
	};
}

function sceneCaptureKey(manifest, items, idx, envInfo) {
	const s = items[idx];
	const batchOrder = items.length > 1 ? { batchOrder: items.map(item => item.hash), index: idx } : null;
	return captureKey({
		kind: envInfo.kind,
		sceneSourceSha256: s.hash,
		studioBuild,
		studioExeSha256: envInfo.studioExeSha256,
		simExeSha256: envInfo.simExeSha256,
		solverKey: solver.key ?? solver.name,
		solverStartup: solver.startup ?? null,
		residue: manifest.creationResidue ?? null,
		flagFileSha256: envInfo.flagFileSha256,
		flagOverrides: envInfo.flagOverrides,
		preludeHash: envInfo.preludeHash,
		clients: envInfo.clients,
		mode: envInfo.mode,
		identity: solver.identity ?? null,
		takes: manifest.takes,
		birthWitness: manifest.birthWitness || false,
		extra: batchOrder,
		requireFlagFile: Boolean(solver.flagFile),
		requireResidue: manifest.creationResidue != null,
	});
}

// Streams a solver-trace log and extracts each tag's ARMED + BEGIN..END bytes without ever reading the whole file into
// one string (a multi-scene traced session can exceed Node's 512 MB string limit).
function extractTraceSections(logFile, tags) {
	const sections = new Map();
	for (const tag of tags) if (tag && !sections.has(tag)) sections.set(tag, { tag, armed: null, lines: [], open: false, complete: false });
	if (!sections.size || !logFile || !fs.existsSync(logFile)) return new Map();
	const active = new Set();
	const onLine = line => {
		const marker = line.includes("PHX ");
		if (marker) for (const t of sections.values()) {
			if (!t.open && !t.complete && line.includes(`PHX ${t.tag} BEGIN`)) {
				t.open = true;
				active.add(t);
			} else if (t.armed == null && line.includes(`PHX ${t.tag} ARMED`)) {
				t.armed = line;
			}
		}
		for (const t of active) t.lines.push(line);
		if (marker) for (const t of [...active]) {
			if (line.includes(`PHX ${t.tag} END`)) {
				t.open = false;
				t.complete = true;
				active.delete(t);
			}
		}
	};
	const fd = fs.openSync(logFile, "r"), buf = Buffer.allocUnsafe(1 << 22);
	try {
		let carry = "", n;
		const decoder = new StringDecoder("utf8");
		while ((n = fs.readSync(fd, buf, 0, buf.length, null)) > 0) {
			const parts = (carry + decoder.write(buf.subarray(0, n))).split("\n");
			carry = parts.pop();
			for (const part of parts) onLine(part.endsWith("\r") ? part.slice(0, -1) : part);
		}
		carry += decoder.end();
		if (carry) onLine(carry.endsWith("\r") ? carry.slice(0, -1) : carry);
	} finally {
		fs.closeSync(fd);
	}
	const out = new Map();
	for (const [tag, t] of sections) {
		if (!t.complete) continue;
		const text = (t.armed && !t.lines.includes(t.armed) ? [t.armed, ...t.lines] : t.lines).join("\n") + "\n";
		out.set(tag, Buffer.from(text, "utf8"));
	}
	return out;
}

function loadManifestItems(names) {
	if (!Array.isArray(names) || !names.length) return [];
	const root = path.join(here, "scenarios");
	const direct = [];
	let allDirect = true;
	for (const name of names) {
		if (typeof name !== "string" || name.includes("..")) { allDirect = false; break; }
		const file = path.join(root, ...name.split("/")) + ".luau";
		if (!fs.existsSync(file)) { allDirect = false; break; }
		direct.push(parseScenario(root, file, fs.readFileSync(file, "utf8")));
	}
	if (allDirect) return direct;
	const byName = new Map(scenarios().map(s => [s.name, s]));
	return names.map(name => byName.get(name)).filter(Boolean);
}

export function tryCaptureCache(manifestOrFile, { dryRun = false } = {}) {
	if (captureCacheOff()) return false;
	let manifest;
	if (typeof manifestOrFile === "string") {
		try { manifest = JSON.parse(fs.readFileSync(manifestOrFile, "utf8")); } catch { return false; }
	} else {
		manifest = manifestOrFile;
	}
	if (!manifest || manifest.timing || manifest.calibration || manifest.freshSession) return false;
	if (!Array.isArray(manifest.names) || !manifest.names.length || !(manifest.takes >= 1)) return false;
	if (manifest.resumed && Object.values(manifest.resumed).some(n => n > 0)) return false;
	const savedSolver = { name: solver.name, startup: solver.startup };
	try {
		useSolver(manifest.solver, manifest.startup);
		const items = loadManifestItems(manifest.names);
		if (items.length !== manifest.names.length) return false;
		const { exe, studioExe } = resolveCaptureBinaries();
		if (!exe || !studioExe || !fs.existsSync(exe) || !fs.existsSync(studioExe)) return false;
		const truthCache = cacheDirectory();
		const flags = solver.flagFile ? pinnedFlagFile(solver, truthCache) : null;
		const envInfo = resolveCaptureKeyEnv(manifest, items, { exe, studioExe, flags });
		if (!envInfo) return false;
		const cache = openCaptureCache(captureCacheDirectory());
		try {
			const hits = [];
			for (let i = 0; i < items.length; i++) {
				const s = items[i];
				const built = sceneCaptureKey(manifest, items, i, envInfo);
				if (!built) return false;
				const excludeSessionIds = manifest.trace ? null : existingTruthSessionIds(truthCache, studio, s.hash, preludeHash);
				const found = cache.get(built.key, { excludeSessionIds });
				if (!found || !Array.isArray(found.meta?.takeLengths) || found.meta.takeLengths.length !== manifest.takes) return false;
				if (!found.meta.sessionId || !(found.meta.clockLength > 0)) return false;
				if (manifest.trace && (!Array.isArray(found.meta.traceLengths) || found.meta.traceLengths.length !== manifest.takes)) return false;
				hits.push({ s, found });
			}
			if (dryRun) return true;
			const scratch = manifest.scratch;
			const traceParts = [];
			let clockBuf = null, firstMeta = null;
			for (const { s, found } of hits) {
				const { meta, payload } = found;
				firstMeta ??= meta;
				let offset = 0;
				const sceneDir = path.join(scratch, s.name);
				fs.mkdirSync(sceneDir, { recursive: true });
				for (let n = 0; n < meta.takeLengths.length; n++) {
					const len = meta.takeLengths[n];
					if (offset + len > payload.length) return false;
					fs.writeFileSync(path.join(sceneDir, n + ".json"), payload.subarray(offset, offset + len));
					offset += len;
				}
				if (offset + meta.clockLength > payload.length) return false;
				clockBuf ??= payload.subarray(offset, offset + meta.clockLength);
				offset += meta.clockLength;
				if (manifest.trace) {
					for (let n = 0; n < meta.traceLengths.length; n++) {
						const len = meta.traceLengths[n];
						if (offset + len > payload.length) return false;
						if (len > 0) traceParts.push(payload.subarray(offset, offset + len));
						offset += len;
					}
				}
			}
			if (!clockBuf || !firstMeta) return false;
			atomic(path.join(scratch, "clock.json"), clockBuf);
			if (truthCache && !manifest.trace && firstMeta.clockId) {
				atomic(path.join(truthCache, studio, "clock", firstMeta.clockId + ".json"), clockBuf);
			}
			const sessionDir = path.join(scratch, "session");
			fs.mkdirSync(sessionDir, { recursive: true });
			atomic(path.join(sessionDir, "native-result.json"), JSON.stringify({
				success: true,
				sessionId: firstMeta.sessionId,
				studioVersion: firstMeta.studioVersion ?? studioBuild,
				cached: true,
			}));
			if (manifest.trace) {
				fs.writeFileSync(path.join(scratch, "solver-trace.log"), Buffer.concat(traceParts));
			}
			fs.writeFileSync(path.join(scratch, "capture-errors.json"), "{}");
			return true;
		} finally {
			cache.close();
		}
	} catch {
		return false;
	} finally {
		useSolver(savedSolver.name, savedSolver.startup);
	}
}

function storeCaptureCache(manifest, items, { exe, studioExe, flags }, native, errors, traceLog) {
	if (captureCacheOff() || manifest.timing || manifest.calibration) return;
	if (!native?.success || !native.sessionId) return;
	if (manifest.resumed && Object.values(manifest.resumed).some(n => n > 0)) return;
	const envInfo = resolveCaptureKeyEnv(manifest, items, { exe, studioExe, flags });
	if (!envInfo) return;
	const clockFile = path.join(manifest.scratch, "clock.json");
	if (!fs.existsSync(clockFile)) return;
	const clockBuf = fs.readFileSync(clockFile);
	let clockId = null;
	try { clockId = JSON.parse(clockBuf.toString("utf8")).id ?? null; } catch {}
	const cleanItems = items.map((s, idx) => ({ s, idx })).filter(({ s }) => !errors[s.name]);
	if (!cleanItems.length) return;
	let traceSections = null;
	if (manifest.trace) {
		const tags = [];
		for (const { s } of cleanItems) for (let n = 0; n < manifest.takes; n++) {
			const file = path.join(manifest.scratch, s.name, n + ".json");
			if (!fs.existsSync(file)) continue;
			try {
				const raw = JSON.parse(fs.readFileSync(file, "utf8"));
				if (raw.traceTag) tags.push(raw.traceTag);
			} catch {}
		}
		traceSections = extractTraceSections(traceLog, tags);
	}
	let cache = null;
	try {
		cache = openCaptureCache(captureCacheDirectory());
		for (const { s, idx } of cleanItems) {
			const built = sceneCaptureKey(manifest, items, idx, envInfo);
			if (!built) continue;
			const takeBuffers = [], traceBuffers = [];
			let valid = true;
			for (let n = 0; n < manifest.takes; n++) {
				const file = path.join(manifest.scratch, s.name, n + ".json");
				if (!fs.existsSync(file)) { valid = false; break; }
				const buf = fs.readFileSync(file);
				let raw;
				try { raw = JSON.parse(buf.toString("utf8")); } catch { valid = false; break; }
				// Single-scene NextGen raw captures must be cold-first so cached entries never serve warm takes as cold.
				if (n === 0 && items.length === 1 && !manifest.trace && raw.order) {
					const cold = Object.values(raw.order).every(o => o?.ordinal === 0 && o.previousSource === null);
					if (!cold) { valid = false; break; }
				}
				takeBuffers.push(buf);
				if (manifest.trace) {
					const sec = raw.traceTag ? traceSections?.get(raw.traceTag) : null;
					if (!sec) { valid = false; break; }
					traceBuffers.push(sec);
				}
			}
			if (!valid) continue;
			const meta = {
				sessionId: native.sessionId,
				studioVersion: native.studioVersion ?? studioBuild,
				clockId,
				takeLengths: takeBuffers.map(b => b.length),
				clockLength: clockBuf.length,
				...(manifest.trace ? { traceLengths: traceBuffers.map(b => b.length) } : {}),
			};
			cache.put(built.key, envInfo.kind, meta, Buffer.concat([...takeBuffers, clockBuf, ...traceBuffers]));
		}
	} catch {} finally {
		cache?.close();
	}
}

// Steps the frame clock forward by 0..3 quarter-frames (SCALE -1.25 = +1 mod 4 physics steps per call) to reach
// targetResidue with 0 wall-clock restarts. Returns true if targetResidue was reached; false to fall back to the
// wall-clock restart roulette (when AV_SIM_QUARTER_STEP=0 or an older simulator replies BAD).
export async function quarterStepResidue({ sim, targetResidue, activations, requestScaleFn = requestScale, env = process.env }) {
	if (env.AV_SIM_QUARTER_STEP === "0") return false;
	const dgt0 = await sim.run(1, 'return string.format("%.17g", workspace.DistributedGameTime)', 15);
	const r0 = timeResidue(dgt0);
	if (r0 == null) return false;
	const steps = (targetResidue - r0 + 4) % 4;
	activations.push({ dgt: dgt0, residue: r0, method: "quarter-step", steps });
	if (steps === 0) return true;
	for (let k = 0; k < steps; k++) {
		const reply = await sim.run(1, requestScaleFn(-1.25), 15);
		if (String(reply).startsWith("BAD\t")) return false;
		if (!String(reply).startsWith("DONE\t")) throw new Error("Frame-clock quarter step was not acknowledged: " + reply);
	}
	const dgt1 = await sim.run(1, 'return string.format("%.17g", workspace.DistributedGameTime)', 15);
	const r1 = timeResidue(dgt1);
	activations.push({ dgt: dgt1, residue: r1, method: "quarter-step", stepped: steps });
	return r1 === targetResidue;
}

// Returns the remaining creation residues (in 0..3) that should be prefetched concurrently as fresh shared sessions
// into capture-cache when running a multi-residue capture (keeping one fresh session / cold first take per residue).
export function requestedSiblingResidues(manifest, argv = process.argv, env = process.env) {
	if (env.AV_CAPTURE_CONCURRENT_RESIDUES === "0") return [];
	if (!manifest || manifest.timing || manifest.calibration || manifest.trace || manifest.freshSession) return [];
	if (manifest.resumed && Object.values(manifest.resumed).some(n => n > 0)) return [];
	if (!Number.isInteger(manifest.creationResidue)) return [];
	let list = null;
	if (Array.isArray(manifest.creationResidues)) {
		list = manifest.creationResidues;
	} else if (typeof manifest.scratch === "string" && path.basename(manifest.scratch).startsWith("residue-" + manifest.creationResidue)) {
		for (let i = 0; i < argv.length; i++) {
			const arg = argv[i];
			let raw = null;
			if (arg === "--creation-residue" && i + 1 < argv.length) raw = argv[i + 1];
			else if (arg.startsWith("--creation-residue=")) raw = arg.slice("--creation-residue=".length);
			if (raw != null) {
				list = raw.split(",").map(v => Number(v.trim()));
				break;
			}
		}
	}
	if (!Array.isArray(list)) return [];
	const unique = [];
	for (const r of list) {
		if (!Number.isInteger(r) || r < 0 || r > 3) return [];
		if (!unique.includes(r)) unique.push(r);
	}
	const idx = unique.indexOf(manifest.creationResidue);
	return idx >= 0 ? unique.slice(idx + 1) : [];
}

function requestedSessionsCount(manifest, argv = process.argv) {
	if (Number.isInteger(manifest?.sessions) && manifest.sessions >= 1) return manifest.sessions;
	for (let i = 0; i < argv.length; i++) {
		const arg = argv[i];
		let raw = null;
		if (arg === "--sessions" && i + 1 < argv.length) raw = argv[i + 1];
		else if (arg.startsWith("--sessions=")) raw = arg.slice("--sessions=".length);
		if (raw != null) {
			const n = Number(raw);
			if (Number.isInteger(n) && n >= 1) return n;
		}
	}
	return 1;
}

function prepareSiblingManifests(manifestFile) {
	if (captureCacheOff() || process.env.AV_CAPTURE_CONCURRENT_RESIDUES === "0") return [];
	let parsed;
	try { parsed = JSON.parse(fs.readFileSync(manifestFile, "utf8")); } catch { return []; }
	const siblings = requestedSiblingResidues(parsed);
	if (!siblings.length) return [];
	const savedSolver = { name: solver.name, startup: solver.startup };
	const out = [];
	try {
		useSolver(parsed.solver, parsed.startup);
		const items = loadManifestItems(parsed.names ?? []);
		if (!items.length || items.length !== (parsed.names?.length ?? 0)) return [];
		const truthCache = cacheDirectory();
		const sessions = requestedSessionsCount(parsed);
		const parentDir = path.dirname(parsed.scratch);
		for (const r of siblings) {
			const stillMissing = !truthCache || items.some(s => cachedResidueSessions(s, parsed.takes, truthCache, r, Boolean(parsed.birthWitness), sessions).length < sessions);
			if (!stillMissing) continue;
			const sibScratch = path.join(parentDir, `prefetch-r${r}-${process.pid}-${Date.now()}`);
			const sibManifest = { ...parsed, creationResidue: r, scratch: sibScratch };
			delete sibManifest.creationResidues;
			if (tryCaptureCache(sibManifest, { dryRun: true })) continue;
			fs.mkdirSync(sibScratch, { recursive: true });
			const sibFile = path.join(sibScratch, "capture.json");
			atomic(sibFile, JSON.stringify(sibManifest));
			out.push({ file: sibFile, scratch: sibScratch, residue: r });
		}
	} catch {
		for (const entry of out) { try { fs.rmSync(entry.scratch, { recursive: true, force: true }); } catch {} }
		return [];
	} finally {
		useSolver(savedSolver.name, savedSolver.startup);
	}
	return out;
}

async function runConcurrentManifests([queue, who, primaryManifest, ...siblingManifests]) {
	const runOne = (manifestFile, inheritStdio) => new Promise(resolve => {
		const child = spawn(
			process.execPath,
			[queue, "run", "--kind", "sim", "--shared", "--who", who, "--", process.execPath, path.join(here, "capture.mjs"), manifestFile],
			{ stdio: inheritStdio ? "inherit" : ["ignore", "ignore", "ignore"], windowsHide: true },
		);
		child.on("error", () => resolve(1));
		child.on("close", code => resolve(code ?? 1));
	});
	const results = await Promise.all([
		runOne(primaryManifest, true),
		...siblingManifests.map(file => runOne(file, false)),
	]);
	process.exitCode = results[0];
}

export function throughQueue(manifest, timingSensitive) {
	if (!timingSensitive && tryCaptureCache(manifest)) return;
	const queue = process.env.R_ENGINE_PHYSICS_QUEUE || ancestorFile(dir => {
		const folder = path.join(dir, ".tools");
		return fs.existsSync(folder) ? fs.readdirSync(folder).map(name => path.join(folder, name, "tools", "session-queue.mjs")) : [];
	});
	if (!queue) throw new Error("Set R_ENGINE_PHYSICS_QUEUE to session-queue.mjs");
	const who = process.env.R_ENGINE_PHYSICS_QUEUE_WHO || "phys-harness";
	if (!timingSensitive) {
		const siblings = prepareSiblingManifests(manifest);
		if (siblings.length) {
			try {
				const result = spawnSync(
					process.execPath,
					[path.join(here, "capture.mjs"), "--run-concurrent", queue, who, manifest, ...siblings.map(s => s.file)],
					{ stdio: "inherit", windowsHide: true },
				);
				if (result.error || result.status !== 0) throw result.error || new Error(`capture session failed (${result.status})`);
				return;
			} finally {
				for (const s of siblings) { try { fs.rmSync(s.scratch, { recursive: true, force: true }); } catch {} }
			}
		}
	}
	// A session is shared unless it names the timing it needs the machine for.
	const slot = timingSensitive ? ["--exclusive", "physics timing or clock capture"] : ["--shared"];
	const result = spawnSync(process.execPath, [queue, "run", "--kind", "sim", ...slot, "--who", who, "--", process.execPath, path.join(here, "capture.mjs"), manifest], { stdio: "inherit", windowsHide: true });
	if (result.error || result.status !== 0) throw result.error || new Error(`capture session failed (${result.status})`);
}

async function capture(file) {
	const manifest = JSON.parse(fs.readFileSync(file, "utf8"));
	useSolver(manifest.solver, manifest.startup);
	const items = manifest.names?.length ? loadManifestItems(manifest.names) : [];
	// Manifests already queued by older launchers used exclusive slots for tagged timing.
	manifest.timing ??= process.env.AV_SESSION_SHARED !== "1";
	if (!manifest.timing && tryCaptureCache(file)) return;
	await recoverTimeouts(manifest, items, attempt => captureSession(attempt, items));
}

async function captureSession(manifest, items) {
	const { takes, resumed = {}, scratch, rEngine: requestedREngine, timing, calibration, birthWitness, creationResidue, trace } = manifest;
	const { exe, studioExe } = resolveCaptureBinaries();
	if (!exe) throw new Error("Simulator executable unavailable. Check the simulator installation and retry capture.");
	if (!studioExe || !fs.existsSync(studioExe)) throw new Error("Set R_ENGINE_PHYSICS_STUDIO to the simulator’s Studio " + studioBuild + " executable and retry capture");
	attestStudio(studioExe);
	// Every role reads the pinned flag file in place of the shared cache, then these overrides.
	const flags = solver.flagFile ? pinnedFlagFile(solver, cacheDirectory()) : null;
	if (flags) Object.assign(process.env, { [`${HARNESS_ENV}_FLAG_FILE`]: flags.file, [`${HARNESS_ENV}_FLAG_OVERRIDES`]: flags.overrides });
	const server = path.join(scratch, "server.luau");
	fs.writeFileSync(server, serverScript(items, timing, birthWitness));
	const place = path.join(scratch, "empty.rbxl");
	const converter = path.join(scratch, "make-place.luau");
	fs.writeFileSync(converter, `local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local args = require("@lune/process").args
fs.writeFile(args[2], roblox.serializePlace(roblox.deserializePlace(fs.readFile(args[1]))))`);
	const rEngine = requestedREngine || process.env.R_ENGINE_BIN || path.join(here, "../../target/release", process.platform === "win32" ? "r-engine.exe" : "r-engine");
	const source = path.join(scratch, "empty.rbxlx");
	fs.writeFileSync(source, solverPlace(fs.readFileSync(path.join(here, "empty.rbxlx"), "utf8"), solver));
	const converted = spawnSync(rEngine, ["lune", converter, source, place], { encoding: "utf8", windowsHide: true });
	if (converted.status !== 0 || !fs.existsSync(place)) throw new Error("Building the empty place failed: " + (converted.error?.message || converted.stderr || converted.stdout));
	checkSolverPlace(fs.readFileSync(place), solver);
	// On the shared Studio 0.747 clock a follower combined as many as four leader frames.
	const help = !timing && spawnSync(exe, ["session", "--help"], { encoding: "utf8", windowsHide: true, timeout: 30_000 });
	const lockstep = Boolean(help && help.status === 0 && /(?:^|\s)--frame-clock(?:\s|$)/m.test(help.stdout + help.stderr));
	if (!timing && !lockstep) {
		const detail = help?.error?.message || help?.stderr?.trim() || "session --help did not advertise --frame-clock";
		throw new Error("Frame clock unavailable: " + detail.replace(/\s+/g," ").slice(0,180) + ". Update the simulator to a build with --frame-clock, then retry capture.");
	}
	const serverOnly = !timing && !calibration && items.length > 0 && items.every(s => s.context === "server");
	if (trace && !serverOnly) throw new Error("capture --solver-trace records server scenes in a server-only session.");
	// Only a trace session (capture --solver-trace, run.mjs traceProbeTakes) traces; a truth session never does.
	const tracing = Boolean(trace);
	const traceLog = tracing ? path.join(scratch, "solver-trace.log") : null;
	// (clockId in the tag: a take resumed from an earlier session never matches this session's markers)
	const traceTag = (s, n, attempt) => tracing ? `${s.name} take ${n} attempt ${attempt} clock ${clockId}` : null;
	// (a clients=2 scene's second player joins too and runs no job; the first client records: run.mjs keeps such scenes apart)
	const clients = serverOnly ? 0 : Math.max(1, ...items.map(s => s.clients ?? 1));
	let idlePercent = null;
	if (calibration) {
		// The exclusive queue drains compiler jobs before this point. Let their pages and
		// remaining work settle, then record CPU idleness again during both measurements.
		const until = Date.now() + 60_000;
		let quiet = 0;
		do {
			const before = cpuTimes();
			await new Promise(resolve => setTimeout(resolve, 2000));
			idlePercent = percentIdle(before);
			quiet = idlePercent >= 75 ? quiet + 1 : 0;
		} while (quiet < 3 && Date.now() < until);
	}
	const clockId = randomUUID();
	const sessionDir = path.join(scratch, "session");
	// A solver-trace session runs on the frame clock like a scored take (the session tool since 2026-12-04 holds each frame until
	// its Heartbeat has run, also in an --exploit session with the log on).
	const clockArgs = timing ? ["--role-env", `${HARNESS_ENV}_TIME_SCALE=`, "--role-env", `${HARNESS_ENV}_FRAME_CLOCK_SHARE=`] : ["--frame-clock"];
	const sim = session(exe, ["session", place, "--studio", studioExe, "--clients", String(clients), ...(clients ? ["--launch-delay-ms", "500"] : []),
		"--trim-every-s", "0", ...clockArgs, ...(solver.identity ? ["--identity", String(solver.identity)] : []),
		...(tracing ? ["--exploit", "--role-env", `${HARNESS_ENV}_FAST_LOG=` + traceLog] : []), "--server-script", server, "--session-dir", sessionDir], !timing && !calibration ? sessionDir : null);
	const errors = {};
	let completed = 0, lastProgress = Date.now();
	const clientReason = "The leading client acknowledged the frame clock and reproduced 60 Hz physical steps.";
	const serverReason = "Every role acknowledged the frame clock and reproduced all fixed free-flight intervals.";
	let sharedTicks = false;
	const activations = [], residueRetries = [];
	let solverEvidence = null;
	// Every role reads the place property back and shows the solver's behaviour before the first scene.
	async function witnessSolver() {
		if (!solver.flagFile) return;
		const roles = {};
		const job = `${solverWitness(dragFree())}
return solverWitness()`;
		for (let i = 1; i <= clients; i++) roles["client " + i] = checkWitness("client " + i, await sim.run(i, job, 30), solver);
		roles.server = checkWitness("server", await sim.run(1, clients ? serverCall("solver") : job, 30), solver);
		solverEvidence = { name: solver.name, startup: solver.startup, build: solver.build, flagFile: flags.flagFile, overrides: flags.overrides,
			solverFlags: flags.solverFlags, simulationFlags: flags.simulationFlags, identity: solver.identity, roles };
	}
	// A round is 24 wall-clock restarts, waiting 25 to 324 ms in each. A wall-clock frame moves the residue by 4 (1/60 s),
	// so a restart changes it only when a frame comes out irregular, and how often that happens drifts with the host:
	// from 16 to 66 % of restarts per hour on 2026-12-04/05. At 16 % one round missed about a quarter of its calls, so a
	// take gets up to 4 rounds in the same session (about 10 s each) before it is dropped. Each take that needed more than
	// one round is listed in the session's clock evidence (residueRetries) with the share of its restarts that moved the
	// residue, and the miss message prints that share, so a drift in the clock shows in the capture log.
	const residueRounds = 4, roundRestarts = 24;
	async function selectResidue(scene, take) {
		if (creationResidue == null) return;
		if (!sharedTicks) throw new Error("A targeted creation residue needs an acknowledged native frame clock.");
		if (await quarterStepResidue({ sim, targetResidue: creationResidue, activations })) return;
		let moved = 0, previous;
		const share = restarts => restarts ? Math.round(100 * moved / restarts) : 0;
		for (let restart = 0; restart < residueRounds * roundRestarts; restart++) {
			const dgt=await sim.run(1,'return string.format("%.17g", workspace.DistributedGameTime)',15);
			const residue = timeResidue(dgt);
			activations.push({ dgt, residue });
			if (restart && residue !== previous) moved++;
			previous = residue;
			if (residue===creationResidue) {
				if (restart>=roundRestarts) residueRetries.push({ scene, take, reached:true, restarts:restart, movedPercent:share(restart) });
				return;
			}
			if (restart && restart % roundRestarts === 0)
				console.error(`${scene} take ${take + 1}: creation residue ${creationResidue} not reached in ${restart} restarts (${share(restart)} % moved the residue); round ${restart / roundRestarts + 1} of ${residueRounds} in this session.`);
			const wall=await sim.run(1,requestScale(1),15);
			if (!String(wall).startsWith("DONE\t")) throw new Error("Wall-clock restart was not acknowledged.");
			await new Promise(resolve=>setTimeout(resolve,25+(restart%roundRestarts)*13));
			const fixed=await sim.run(1,requestScale(-1),15);
			if (!String(fixed).startsWith("DONE\t")) throw new Error("Frame-clock restart was not acknowledged.");
		}
		const restarts = residueRounds * roundRestarts;
		residueRetries.push({ scene, take, reached:false, restarts, movedPercent:share(restarts - 1) });
		throw new Error(`The native clock did not reach creation residue ${creationResidue} in ${residueRounds} rounds of ${roundRestarts} restarts (${share(restarts - 1)} % moved the residue). Retry the short control in a fresh shared session.`);
	}
	async function record(s, n, clock, initial) {
		try {
			const destination = path.join(scratch, s.name, n + ".json");
			fs.mkdirSync(path.dirname(destination), { recursive: true });
			const rejected = [];
			let raw;
			const attempts = 4;
			for (let attempt = 1; attempt <= attempts; attempt++) {
				await selectResidue(s.name, n);
				const tag = traceTag(s, n, attempt);
				const result = attempt === 1 && initial ? initial : await take(sim, 1, s, timing, birthWitness, serverOnly, tag, Boolean(trace));
				sim.checkClock();
				if (tag) result.traceTag = tag;
				if (creationResidue != null && timeResidue(result.birth?.[s.context]?.sceneDgt)!==creationResidue) {
					if (attempt===attempts) throw new Error(`Native scene creation missed the requested residue on all ${attempts} attempts.`);
					continue;
				}
				let poor;
				if (!timing) for (const [side, cadence] of Object.entries(result.cadence)) {
					if (clock === "frame") {
						const i = cadence.dt.findIndex(step => !isFrameDelta(step));
						if (i >= 0) poor = { side, frame: i + 1, step: cadence.dt[i], elapsed: cadence.wall[i] };
					} else if (cadence.slow) poor = { side, ...cadence.slow };
					if (poor) break;
				}
				if (!poor) { raw = result; break; }
				rejected.push({ attempt, ...poor });
				const reason = `${poor.side} frame ${poor.frame}, dt ${poor.step.toFixed(5)} s, ${clock === "frame" ? "game" : "wall"} ${poor.elapsed.toFixed(5)} s`;
				fs.writeFileSync(destination + ".rejected-" + attempt, JSON.stringify(result.cadence));
				if (attempt === attempts) throw new Error(`${attempts} rejected takes on the ${clock} clock (${reason}). Retry the capture to reuse accepted takes.`);
				console.error(`Dropped ${s.name} take ${n + 1} (${reason}), retrying.`);
			}
			const roles = Object.fromEntries(Object.keys(raw.sides).map(side => [side, clock === "frame"
				? (side === "client" ? "leading-client" : serverOnly ? "leading-server" : "lockstep-server") : side]));
			const clockReason = timing ? "Exclusive performance measurement uses the normal clock." : s.context === "client" ? clientReason : serverReason;
			fs.writeFileSync(destination, JSON.stringify({ hash: s.hash, preludeHash, studio, ...(solverEvidence ? { solver: solverEvidence } : {}), mode: timing ? "timing" : "trace", clock, clockReason, roles, ...(timing ? {} : { clockId }), ...(clients > 1 ? { clients } : {}), rejected, ...raw }));
			completed++;
			if (Date.now() - lastProgress >= 30_000) {
				console.error(`Captured ${completed} new takes, latest ${s.name}.`);
				lastProgress = Date.now();
			}
		} catch (error) {
			if (error.sessionLost) throw error;
			errors[s.name] = error.message;
			console.error(`${s.name} take ${n + 1}: ${error.message}`);
		}
	}
	try {
		await sim.ready;
		await witnessSolver();
		const clientClock = timing ? "normal" : "frame";
		if (!timing) {
			const evidence = await selectClock(sim, clients, scratch, calibration);
			sharedTicks = true;
			if (calibration && clientClock === "frame" && evidence.seed?.frame) {
				const seed = scenarios().find(s => s.name === evidence.seed.name);
				await record(seed, 0, "frame", evidence.seed.frame);
				await record(seed, 1, "frame");
			}
		}
		for (const s of items) {
			const n = resumed[s.name] ?? 0;
			if (!n) continue;
			const folder = path.join(scratch, s.name);
			const first = JSON.parse(fs.readFileSync(path.join(folder, "0.json")));
			if ((first.clock === "frame") === (clientClock === "frame" && (s.context === "client" || sharedTicks))) continue;
			for (let i = 0; i < n; i++) fs.renameSync(path.join(folder, i + ".json"), path.join(folder, i + ".other-clock.json"));
			resumed[s.name] = 0;
		}
		const jobs = Array.from({ length: takes }, (_, n) => items.filter(s => n >= (resumed[s.name] ?? 0)).map(s => ({ s, n }))).flat();
		for (const { s, n } of jobs.filter(({ s }) => s.context === "client")) await record(s, n, clientClock);
		const serverJobs = jobs.filter(({ s }) => s.context !== "client");
		for (const { s, n } of serverJobs) await record(s, n, clientClock);
		if (sharedTicks) {
			const reply = await sim.run(1, requestScale(1), 18);
			if (!String(reply).startsWith("DONE\t")) throw new Error("The shared clock did not acknowledge the end of the recording.");
		}
	} finally {
		try { await sim.close(); }
		catch (error) {
			if (error.clockLost) throw error;
			const report = path.join(scratch, "session", "native-result.json");
			const native = fs.existsSync(report) && JSON.parse(fs.readFileSync(report, "utf8"));
			if (nativeJobTimeout(native)) {
				error.nativeTimeout = attestedSession(scratch, studioExe, report, true);
				throw error;
			}
			if (sim.transportLoss) {
				const roles = [native?.server, ...(native?.clients ?? [])];
				for (const role of roles) {
					if (!role?.logPath || !fs.existsSync(role.logPath)) continue;
					const lines = fs.readFileSync(role.logPath, "utf8").split(/\r?\n/);
					const reason = lines.findLast(line => line.includes("headless_session connection_closed reason="));
					if (reason) console.error(reason);
				}
				throw sim.transportLoss;
			}
			const log = native?.server?.stdoutPath?.replace(/\.out$/, ".err");
			const detail = log && fs.existsSync(log) ? fs.readFileSync(log, "utf8").trim() : "";
			throw new Error([error.message, native?.failure, detail].filter(Boolean).join("\n"));
		}
	}
	// version() returns "?" in some playing clients and servers. The supervisor reads the
	// executable's version resource and reports native health independently of the Luau job.
	const native = attestedSession(scratch, studioExe);
	if (!timing) {
		const { cacheDirectory, atomic, keepAcceptedTakes } = await import("./truth.mjs");
		const cache = cacheDirectory();
		const file = path.join(scratch, "clock.json");
		const evidence = JSON.parse(fs.readFileSync(file, "utf8"));
		if (calibration) {
			if (cache && evidence.seed && evidence.clock === "frame") {
				const seed = scenarios().find(s => s.name === evidence.seed.name);
				evidence.seed.cachedTakes = keepAcceptedTakes(seed, scratch, 2, cache, "trace", native.sessionId);
			}
			const trial = spawnSync(exe, ["session", place, "--studio", studioExe, "--clients", "0", "--trim-every-s", "0", "--session-dir", path.join(scratch, "server-only")],
				{ input: '{"stop":true}\n', encoding: "utf8", windowsHide: true, timeout: 90_000 });
			evidence.serverOnly = { exit: trial.status, detail: (trial.error?.message || trial.stderr || trial.stdout || "").trim().slice(-1200) };
		}
		Object.assign(evidence, { ...(sessionSources.has(sim) ? { sourceOrder: sessionSources.get(sim) } : {}), id: clockId, studio, sessionId: native.sessionId, exclusive: Boolean(calibration), idlePercent, flagCache: native.flagCache, ...(solverEvidence ? { solver: solverEvidence } : {}) });
		if (native.clockChecks) evidence.checks = native.clockChecks;
		if (creationResidue != null) Object.assign(evidence,{creationResidue,activations,...(residueRetries.length ? {residueRetries} : {})});
		atomic(file, JSON.stringify(evidence));
		// (a solver-trace session's evidence stays out of the shared clock cache)
		if (cache && !trace) atomic(path.join(cache, studio, "clock", clockId + ".json"), JSON.stringify(evidence));
	}
	if (Object.keys(errors).length && !trace) {
		const { cacheDirectory, keepAcceptedTakes } = await import("./truth.mjs");
		for (const s of items.filter(item => errors[item.name])) {
			try {
				const n = keepAcceptedTakes(s, scratch, takes, cacheDirectory(), timing ? "timing" : "trace", native.sessionId);
				if (n) errors[s.name] += `; retained ${n}/${takes} attested takes for the next capture`;
			} catch (error) { errors[s.name] += "; partial capture: " + error.message; }
		}
	}
	fs.writeFileSync(path.join(scratch, "capture-errors.json"), JSON.stringify(errors));
	storeCaptureCache(manifest, items, { exe, studioExe, flags }, native, errors, traceLog);
}

if (process.argv[1] && path.resolve(process.argv[1]) === path.join(here, "capture.mjs")) {
	if (process.argv[2] === "--run-concurrent") {
		runConcurrentManifests(process.argv.slice(3)).catch(error => { console.error(error.message); process.exitCode = 1; });
	} else {
		capture(process.argv[2]).catch(error => { console.error(error.message); process.exitCode = 1; });
	}
}
