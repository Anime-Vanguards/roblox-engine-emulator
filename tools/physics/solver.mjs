// Which Roblox physics solver a capture records. `legacy` is the solver every fixture under
// expected/<group>/ was measured with. `nextgen` is Workspace.NextGenerationPhysicsSolver = Enabled
// (the Next Generation Physics Solver beta, announced 2026-12-02), kept apart under expected/nextgen/.
//
// Measured 2026-12-02 on Studio 0.747.0.7471481 and 0.748.0.7481526, a high mass ratio stack, a
// heavy-ended ball-socket chain, a stiff spring on a light part and a free-flight body, all four creation
// phases, two takes each: Enabled switches the solver only when the rollout-property flag is on; the beta
// flag alone (Studio's Beta Features gate) changes nothing; Disabled and Default stay on the legacy solver
// bit for bit. Both builds gave identical bits for both solvers. Free flight is identical under both solvers.
import fs from "node:fs";
import path from "node:path";
import { createHash } from "node:crypto";

const sha256 = text => createHash("sha256").update(text).digest("hex");

// The new solver's own flags (its server-delivered tuning) make up a capture's flag identity. Studio's beta
// UI gate and rollout-property flags come from `overrides`, so a refreshed flag cache that adds them changes
// nothing. The wider simulation family is recorded beside it for provenance: Studio refreshes the cache with
// unrelated Sim* flags (runtime content, pose-history storage) often enough that pinning it would stop captures.
const solverFlag = /Primal|PhysicsSolver/;
const simulationFlag = /Primal|PhysicsSolver|^[DS]?F(?:Flag|Int|String|Log)(?:Debug)?(?:Sim|Physics|Humanoid|Solver|PGS)/;

export const solvers = {
	legacy: { name: "legacy" },
	nextgen: {
		name: "nextgen",
		property: 2, // Enum.RolloutState.Enabled
		overrides: "FFlagNextGenerationPhysicsSolverBetaFeature=True;FFlagNextGenerationPhysicsSolverThreePhaseRolloutProperty=True",
		// SHA-256 of the effective solver flags (flag cache plus overrides, see solverFlags) the pilot measured
		// on 2026-12-02. A cache with other solver flags stops the capture instead of mixing truth.
		flags: "c2580a39fdb3bb46a9755217f886a4d91f7629730223bfbfee6baa432f978513",
		// Game scripts cannot read the property (PluginOrOpenCloud); session identity 8 can.
		identity: 8,
	},
};

export function solverFlags(cacheText, overrides, family = solverFlag) {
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

// The simulator applies the Studio flag cache, then ROBLOX_SIM_FLAG_OVERRIDES. Check both against the pin.
export function pinnedFlags(profile, archive) {
	let file = process.env.REE_PHYSICS_FLAG_CACHE;
	if (!file || !fs.existsSync(file)) throw new Error("Set REE_PHYSICS_FLAG_CACHE to the Studio flag cache the simulator reads");
	const inherited = process.env.ROBLOX_SIM_FLAG_OVERRIDES;
	if (inherited && inherited !== profile.overrides) throw new Error("ROBLOX_SIM_FLAG_OVERRIDES is set; unset it so the capture applies only the pinned " + profile.name + " flags");
	const cacheText = fs.readFileSync(file, "utf8");
	const effective = solverFlags(cacheText, profile.overrides);
	const pinFile = archive && path.join(archive, "solver-flags", profile.flags + ".json");
	if (archive && effective.sha256 === profile.flags && !fs.existsSync(pinFile)) {
		fs.mkdirSync(path.dirname(pinFile), { recursive: true });
		fs.writeFileSync(pinFile, effective.text);
	}
	if (effective.sha256 !== profile.flags) {
		let detail = "";
		if (pinFile && fs.existsSync(pinFile)) {
			const pinned = JSON.parse(fs.readFileSync(pinFile, "utf8"));
			const names = [...new Set([...Object.keys(pinned), ...Object.keys(effective.flags)])].filter(n => pinned[n] !== effective.flags[n]);
			detail = " Changed: " + names.slice(0, 12).map(n => `${n} ${pinned[n] ?? "(unset)"} -> ${effective.flags[n] ?? "(unset)"}`).join(", ") + (names.length > 12 ? `, and ${names.length - 12} more` : "") + ".";
		}
		throw new Error(`The Studio flag cache's solver flags (SHA-256 ${effective.sha256.slice(0, 12)}) differ from the ${profile.name} pin ${profile.flags.slice(0, 12)}.${detail} Re-prove the solver switch and re-pin before capturing.`);
	}
	const cache = JSON.parse(cacheText);
	return { overrides: profile.overrides, flags: effective.sha256, count: Object.keys(effective.flags).length,
		simulationFlags: solverFlags(cache, profile.overrides, simulationFlag).sha256, cacheSha256: sha256(cacheText) };
}

// The place carries the property; rbx-dom keeps it as an unknown Enum property. Check the binary place.
export function solverPlace(xml, profile) {
	if (!profile.property) return xml;
	const marker = '<bool name="StreamingEnabled">false</bool>';
	if (!xml.includes(marker)) throw new Error("empty.rbxlx lost its Workspace properties");
	return xml.replace(marker, `${marker}\n\t\t<token name="NextGenerationPhysicsSolver">${profile.property}</token>`);
}

export function checkSolverPlace(bytes, profile) {
	if (!profile.property) return;
	const name = Buffer.from("NextGenerationPhysicsSolver");
	const at = bytes.indexOf(name);
	// PROP chunk: name, then type 0x12 (Enum), then one big-endian u32 for the single Workspace.
	const value = at < 0 ? null : bytes.subarray(at + name.length, at + name.length + 5);
	if (!value || value[0] !== 0x12 || value.readUInt32BE(1) !== profile.property)
		throw new Error("The capture place does not carry Workspace.NextGenerationPhysicsSolver = " + profile.property);
}

// Property read-back plus a behaviour no other solver shows: a 0.01-density ball on a stiff spring
// (1e5 studs/s^2 per stud, free length 5) holds at its free length under nextgen and leaves the world
// under legacy within one frame (-3.5e10 studs measured on 0.747).
export const solverWitness = `local function solverWitness()
	local rs = game:GetService("RunService")
	local okRead, value = pcall(function() return workspace.NextGenerationPhysicsSolver end)
	local folder = Instance.new("Folder")
	folder.Name = "__PhysicsSolverWitness"
	local top = Instance.new("Part")
	top.Anchored = true
	top.CanCollide = false
	top.Position = Vector3.new(0, 300, 400)
	top.Parent = folder
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.new(1, 1, 1)
	ball.CanCollide = false
	ball.CustomPhysicalProperties = PhysicalProperties.new(0.01, 0.3, 0.5)
	ball.Position = Vector3.new(0, 292, 400)
	ball.Parent = folder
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
	return { property = if okRead then value.Name else "unreadable", springY = string.format("%.9g", y) }
end`;

export function checkWitness(role, result, profile) {
	const y = Number(result?.springY);
	const held = Math.abs(y - 295) < 0.01;
	const property = result?.property;
	if (profile.name === "nextgen" ? property !== "Enabled" || !held : held)
		throw new Error(`${role} solver witness: property ${property}, spring at ${result?.springY} (nextgen holds 295)`);
	return { property, springY: result.springY, solver: held ? "nextgen" : "legacy" };
}
