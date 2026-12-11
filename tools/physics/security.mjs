import fs from "node:fs";
import path from "node:path";
import { here } from "./scenario.mjs";

// Members a game script (identity 2) may not use, read from r-engine's data/reflection-security.json, on the classes
// physics scenes reach. Members gated on unrelated classes share names (File.Size, SurfaceGui.Shape), so only
// these classes count.
const classes = new Set(["Instance", "PVInstance", "BasePart", "Part", "FormFactorPart", "MeshPart", "TriangleMeshPart", "PartOperation",
	"UnionOperation", "TrussPart", "WedgePart", "CornerWedgePart", "Seat", "VehicleSeat", "SpawnLocation", "Model", "WorldRoot", "Workspace",
	"Terrain", "Attachment", "Bone", "Constraint", "JointInstance", "Weld", "Motor6D", "BallSocketConstraint", "RigidConstraint",
	"AnimationConstraint", "Humanoid", "Explosion", "RunService", "PhysicsService", "Players", "Player", "DataModel", "Debris", "Camera", "Lighting"]);
let table = null;

function gatedTable() {
	if (table) return table;
	table = new Map();
	const security = JSON.parse(fs.readFileSync(path.join(here, "../../data/reflection-security.json"), "utf8"));
	const add = (name, owner, access, level) => {
		if (!level || level === "None") return;
		if (!table.has(name)) table.set(name, []);
		table.get(name).push({ owner, access });
	};
	for (const c of security.extend) {
		if (!classes.has(c.name)) continue;
		for (const kind of ["properties", "methods", "events", "callbacks"]) {
			for (const m of Array.isArray(c[kind]) ? c[kind] : []) for (const [access, level] of Object.entries(m.permits ?? {})) add(m.name, c.name, access, level);
			for (const [name, permits] of Object.entries(c.permits?.[kind] ?? {})) for (const [access, level] of Object.entries(permits)) add(name, c.name, access, level);
		}
	}
	return table;
}

// The gated members a scene's Luau uses by name, such as "Workspace.FallenPartsDestroyHeight Write".
export function gatedMembers(text) {
	const gated = gatedTable(), found = new Set();
	const code = text.replace(/--\[(=*)\[[\s\S]*?\]\1\]/g, "").replace(/--[^\n]*/g, "");
	for (const [, member, use] of code.matchAll(/[.:]([A-Za-z][A-Za-z0-9]*)\b(\s*=(?!=)|\s*\(|\s*:\s*(?:Connect|Once|Wait)\b)?/g)) {
		const access = !use ? "Read" : use.includes("(") ? "Call" : use.includes("=") ? "Write" : "Listen";
		for (const entry of gated.get(member) ?? []) if (entry.access === access) found.add(`${entry.owner}.${member} ${access}`);
	}
	return [...found].sort();
}
