// Which Roblox physics solver a capture records, on which Studio build, with which engine flags. `legacy` is
// the solver every fixture under expected/<group>/ was measured with, on Studio 0.747. `nextgen` is
// Workspace.NextGenerationPhysicsSolver = Enabled (the Next Generation Physics Solver beta, announced
// 2026-12-02), kept apart under expected/nextgen/.
//
// Measured 2026-12-02/03 with a high mass ratio stack, a heavy-ended ball-socket chain, a stiff spring on a
// light part and a free-flight body, all four creation phases, two takes each: Enabled switches the solver
// only when the rollout-property flag is on; the beta flag alone (Studio's Beta Features gate) changes
// nothing; Disabled and Default stay on the legacy solver bit for bit. Free flight is identical under both
// solvers. The new solver's bits differ between Studio 0.747 and 0.749 from the first contact frame, so its
// truth follows the build the beta ships in.
import fs from "node:fs";
import path from "node:path";
import { createHash } from "node:crypto";
import { HARNESS_ENV } from "./harness.mjs";

const sha256 = bytes => createHash("sha256").update(bytes).digest("hex");

const rollout = { Default: 0, Disabled: 1, Enabled: 2 };
const stepping = { Default: 0, Fixed: 1, Adaptive: 2 }; // Enum.PhysicsSteppingMethod

export const solvers = {
	legacy: { name: "legacy", build: "0.747.0.7471481", studioFolder: "version-63eb6055af4e4688" },
	nextgen: {
		name: "nextgen",
		build: "0.749.0.7491426",
		studioFolder: "version-7f4fdf0456f844a4",
		property: 2, // Enum.RolloutState.Enabled
		overrides: "FFlagNextGenerationPhysicsSolverBetaFeature=True;FFlagNextGenerationPhysicsSolverThreePhaseRolloutProperty=True",
		// SHA-256 of the whole Studio flag cache every role reads (the capture harness's flag-file variable, harness.mjs), snapshotted 2026-12-03
		// 02:28 local time. Studio refreshes the shared cache often, and flags outside the solver family moved
		// nextgen bits on one build, so the capture reads this file instead and checks each role's read of it.
		flagFile: "bd28d8f7e943666f16a9020731cc1541e288950639096a660cac1e1f05d2f335",
		// Scenario scripts run at the ordinary game identity, as the 0.747 captures did: identity 8 accepts writes
		// a game script cannot make (Workspace.FallenPartsDestroyHeight). A game script cannot read the solver
		// property or StreamingTargetRadius (PluginOrOpenCloud), so the witness reports them as unreadable and
		// the capture relies on the place file and the spring's behaviour.
		identity: 2,
	},
};

// Place settings a capture can pin besides the solver property and streaming: Workspace.PhysicsSteppingMethod
// (--stepping), Workspace.TouchesUseCollisionGroups (--touches-use-collision-groups) and Workspace.FluidForces
// (--fluid-forces). Each pinned setting adds to the profile key, so its truth has its own folder; r-engine reads them
// from the profile's place. FluidForces has no script access, so only the place check confirms it.
const fluidForces = { Default: 0, Experimental: 1 }; // Enum.FluidForces
export function startupProfile(name, { setting, radius, method, touchGroups, fluid } = {}) {
	if (!Object.hasOwn(solvers, name)) throw new Error("Choose --solver legacy or nextgen");
	const base = solvers[name];
	if (name === "legacy") {
		if (setting != null || radius != null || method != null || touchGroups != null || fluid != null) throw new Error("Startup settings require --solver nextgen (Studio 0.749).");
		return base;
	}
	setting ??= "Enabled";
	if (!Object.hasOwn(rollout, setting)) throw new Error("Choose --solver-setting Enabled, Default or Disabled.");
	if (radius != null && (!/^\d+$/.test(String(radius)) || !Number.isSafeInteger(Number(radius)) || Number(radius) < 1 || Number(radius) > 2147483647))
		throw new Error("--streaming requires a positive integer target radius in studs.");
	if (method != null && !Object.hasOwn(stepping, method)) throw new Error("Choose --stepping Fixed, Adaptive or Default.");
	if (touchGroups != null && typeof touchGroups !== "boolean") {
		if (!["on", "off", "true", "false"].includes(String(touchGroups))) throw new Error("Choose --touches-use-collision-groups on or off.");
		touchGroups = ["on", "true"].includes(String(touchGroups));
	}
	if (fluid != null && !Object.hasOwn(fluidForces, fluid)) throw new Error("Choose --fluid-forces Default or Experimental.");
	const streamingRadius = radius == null ? null : Number(radius);
	const places = (method != null ? `-stepping-${method.toLowerCase()}` : "") + (touchGroups != null ? `-touchgroups-${touchGroups ? "on" : "off"}` : "") +
		(fluid != null ? `-fluid-${fluid.toLowerCase()}` : "");
	const key = setting === "Enabled" && streamingRadius == null && !places ? name :
		`${name}-${setting.toLowerCase()}-streaming-${streamingRadius ?? "off"}${places}`;
	return { ...base, key, property: rollout[setting], startup: { setting, radius: streamingRadius,
		...(method != null ? { method } : {}), ...(touchGroups != null ? { touchGroups } : {}), ...(fluid != null ? { fluid } : {}) } };
}

// Provenance only: hashes of the solver's own flags and of the wider simulation family in a flag file, with
// the overrides applied, so two pins can be compared without opening them.
const solverFamily = /Primal|PhysicsSolver/;
const simulationFamily = /Primal|PhysicsSolver|^[DS]?F(?:Flag|Int|String|Log)(?:Debug)?(?:Sim|Physics|Humanoid|Solver|PGS)/;
export function solverFlags(cacheText, overrides, family = solverFamily) {
	const cache = typeof cacheText === "string" ? JSON.parse(cacheText) : cacheText;
	const flags = Object.fromEntries(Object.entries(cache).filter(([name]) => family.test(name) && !name.endsWith("_Staged")));
	for (const pair of overrides ? overrides.split(";") : []) {
		const at = pair.indexOf("=");
		flags[pair.slice(0, at)] = pair.slice(at + 1);
	}
	const sorted = Object.fromEntries(Object.entries(flags).sort(([a], [b]) => a < b ? -1 : a > b ? 1 : 0));
	const text = JSON.stringify(sorted);
	return { flags: sorted, text, sha256: sha256(text) };
}

// The pinned flag file lives beside the truth, named by its SHA-256. The simulator reads it in full in place of
// the shared cache, then applies the overrides. Returns the environment a session needs.
export function pinnedFlagFile(profile, cache) {
	const file = process.env.R_ENGINE_PHYSICS_FLAG_FILE || (cache && path.join(cache, "flag-files", profile.flagFile + ".json"));
	if (!file || !fs.existsSync(file))
		throw new Error(`The ${profile.name} flag file ${profile.flagFile.slice(0, 12)} is missing. Set R_ENGINE_PHYSICS_FLAG_FILE to the pinned StudioAppSettings.json snapshot.`);
	const bytes = fs.readFileSync(file);
	const actual = sha256(bytes);
	if (actual !== profile.flagFile)
		throw new Error(`${file} has SHA-256 ${actual.slice(0, 12)}, the ${profile.name} pin is ${profile.flagFile.slice(0, 12)}.`);
	for (const [key, value] of [[`${HARNESS_ENV}_FLAG_FILE`, path.resolve(file)], [`${HARNESS_ENV}_FLAG_OVERRIDES`, profile.overrides]])
		if (process.env[key] && process.env[key] !== value) throw new Error(`${key} is set; unset it so the capture applies only the pinned ${profile.name} flags`);
	const cacheText = bytes.toString("utf8");
	return { file: path.resolve(file), flagFile: actual, overrides: profile.overrides,
		solverFlags: solverFlags(cacheText, profile.overrides).sha256,
		simulationFlags: solverFlags(cacheText, profile.overrides, simulationFamily).sha256 };
}

// Each role logs the flag cache it applied: `flag_cache source=file|shared bytes=N sha256=<hex>`.
export function flagCacheReads(native) {
	const roles = [["server", native?.server], ...(native?.clients ?? []).map((c, i) => ["client " + (i + 1), c])];
	return Object.fromEntries(roles.filter(([, role]) => role?.logPath).map(([name, role]) => {
		const text = fs.existsSync(role.logPath) ? fs.readFileSync(role.logPath, "utf8") : "";
		const reads = [...text.matchAll(/flag_cache source=(\w+) bytes=(\d+) sha256=([0-9a-f]{64})/g)];
		const last = reads.at(-1);
		return [name, last ? { source: last[1], bytes: Number(last[2]), sha256: last[3] } : null];
	}));
}

export function checkFlagCacheReads(native, profile) {
	const reads = flagCacheReads(native);
	if (!Object.keys(reads).length) throw new Error("The native session report names no role logs to check the flag file against.");
	for (const [role, read] of Object.entries(reads))
		if (read?.source !== "file" || read.sha256 !== profile.flagFile)
			throw new Error(`${role} applied flag cache ${read ? read.source + " " + read.sha256.slice(0, 12) : "(no flag_cache line)"}, not the ${profile.name} flag file ${profile.flagFile.slice(0, 12)}. Use a capture harness that reads ${HARNESS_ENV}_FLAG_FILE.`);
	return reads;
}

// The place carries the property; rbx-dom keeps it as an unknown Enum property. Check the binary place.
export function solverPlace(xml, profile) {
	if (profile.property == null) return xml;
	const marker = '<bool name="StreamingEnabled">false</bool>';
	if (!xml.includes(marker)) throw new Error("empty.rbxlx lost its Workspace properties");
	const radius = profile.startup?.radius;
	const streaming = radius == null ? marker : `<bool name="StreamingEnabled">true</bool>\n\t\t<int name="StreamingTargetRadius">${radius}</int>`;
	const { method, touchGroups, fluid } = profile.startup ?? {};
	const places = (method != null ? `\n\t\t<token name="PhysicsSteppingMethod">${stepping[method]}</token>` : "") +
		(touchGroups != null ? `\n\t\t<bool name="TouchesUseCollisionGroups">${touchGroups}</bool>` : "") +
		(fluid != null ? `\n\t\t<token name="FluidForces">${fluidForces[fluid]}</token>` : "");
	return xml.replace(marker, `${streaming}\n\t\t<token name="NextGenerationPhysicsSolver">${profile.property}</token>${places}`);
}

// PROP chunk of the single Workspace: name, then the type (0x12 Enum, one big-endian u32; 0x02 Bool, one byte).
function placeValue(bytes, property, type) {
	const length = Buffer.alloc(4);
	length.writeUInt32LE(Buffer.byteLength(property));
	const name = Buffer.concat([length, Buffer.from(property)]);
	const at = bytes.indexOf(name);
	const value = at < 0 ? null : bytes.subarray(at + name.length, at + name.length + (type === 0x12 ? 5 : 2));
	return !value || value.length < 2 || value[0] !== type ? null : type === 0x12 ? value.readUInt32BE(1) : value[1];
}

export function checkSolverPlace(bytes, profile) {
	if (profile.property == null) return;
	if (placeValue(bytes, "NextGenerationPhysicsSolver", 0x12) !== profile.property)
		throw new Error("The capture place does not carry Workspace.NextGenerationPhysicsSolver = " + profile.property);
	const { method, touchGroups } = profile.startup ?? {};
	if (method != null && placeValue(bytes, "PhysicsSteppingMethod", 0x12) !== stepping[method])
		throw new Error("The capture place does not carry Workspace.PhysicsSteppingMethod = " + method);
	if (touchGroups != null && placeValue(bytes, "TouchesUseCollisionGroups", 0x02) !== Number(touchGroups))
		throw new Error("The capture place does not carry Workspace.TouchesUseCollisionGroups = " + touchGroups);
	const { fluid } = profile.startup ?? {};
	if (fluid != null && placeValue(bytes, "FluidForces", 0x12) !== fluidForces[fluid])
		throw new Error("The capture place does not carry Workspace.FluidForces = " + fluid);
}

// Property read-back plus a behaviour no other solver shows: a 0.01-density ball on a stiff spring
// (1e5 studs/s^2 per stud, free length 5) holds at its free length under nextgen and leaves the world
// under legacy within one frame (-3.5e10 studs measured on 0.747).
export const solverWitness = (dragFree = false) => `local function solverWitness()
	local rs = game:GetService("RunService")
	local okRead, value = pcall(function() return workspace.NextGenerationPhysicsSolver end)
	local folder = Instance.new("Folder")
	folder.Name = "__PhysicsSolverWitness"
	local top = Instance.new("Part")
	top.Anchored = true
	top.CanCollide = false
	top.Position = Vector3.new(0, 300, 400)
${dragFree ? "\ttop.EnableFluidForces = false\n" : ""}	top.Parent = folder
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.new(1, 1, 1)
	ball.CanCollide = false
	ball.CustomPhysicalProperties = PhysicalProperties.new(0.01, 0.3, 0.5)
	ball.Position = Vector3.new(0, 292, 400)
${dragFree ? "\tball.EnableFluidForces = false\n" : ""}	ball.Parent = folder
	local a0 = Instance.new("Attachment") a0.Parent = top
	local a1 = Instance.new("Attachment") a1.Parent = ball
	local spring = Instance.new("SpringConstraint")
	spring.Attachment0, spring.Attachment1 = a0, a1
	spring.FreeLength, spring.Stiffness, spring.Damping = 5, 1e5, 0
	spring.Parent = ball
	folder.Parent = workspace
	if rs:IsServer() then ball:SetNetworkOwner(nil) end
	for _ = 1, 10 do rs.PostSimulation:Wait() end
	local y = ball.Position.Y
	folder:Destroy()
	local okRadius, radius = pcall(function() return workspace.StreamingTargetRadius end)
	local okMethod, method = pcall(function() return workspace.PhysicsSteppingMethod.Name end)
	local okGroups, groups = pcall(function() return workspace.TouchesUseCollisionGroups end)
	return { property = if okRead then value.Name else "unreadable", springY = string.format("%.9g", y),
		streaming = workspace.StreamingEnabled, radius = if okRadius then radius else "unreadable",
		method = if okMethod then method else "unreadable", touchGroups = if okGroups then groups else "unreadable" }
end`;

export function checkWitness(role, result, profile) {
	const y = Number(result?.springY);
	const held = Math.abs(y - 295) < 0.01;
	const property = result?.property;
	const setting = profile.startup?.setting ?? "Enabled";
	// A game-identity witness cannot read the property: Enabled must then hold the spring and Disabled drop it.
	const unread = property === "unreadable" && profile.identity === 2;
	const behaves = setting === "Enabled" ? held : setting === "Disabled" && unread ? !held : true;
	if (profile.name === "nextgen" ? (property !== setting && !unread) || !Number.isFinite(y) || !behaves : held)
		throw new Error(`${role} solver witness: property ${property}, spring at ${result?.springY} (nextgen holds 295)`);
	const radiusUnread = result?.radius === "unreadable" && profile.identity === 2;
	if (profile.name === "nextgen" && (result.streaming !== (profile.startup?.radius != null) ||
		(result.streaming && !radiusUnread && result.radius !== profile.startup.radius)))
		throw new Error(`${role} startup witness: streaming=${result.streaming}, target radius=${result.radius}`);
	const { method, touchGroups } = profile.startup ?? {};
	// A game script cannot read either setting (COVERAGE-O, 2026-12-04): at identity 2 the binary place check is the evidence.
	const readable = value => !(value === "unreadable" && profile.identity === 2);
	if ((method != null && readable(result.method) && result.method !== method) ||
		(touchGroups != null && readable(result.touchGroups) && result.touchGroups !== touchGroups))
		throw new Error(`${role} place witness: PhysicsSteppingMethod=${result.method}, TouchesUseCollisionGroups=${result.touchGroups}`);
	return { property, springY: result.springY, solver: held ? "nextgen" : "legacy",
		streaming: result.streaming, radius: result.radius, ...(method != null ? { method: result.method } : {}),
		...(touchGroups != null ? { touchGroups: result.touchGroups } : {}) };
}
