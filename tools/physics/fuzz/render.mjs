import { endpoints } from "./mechanisms.mjs";

const quote = JSON.stringify;
const vec = a => `Vector${a.length}.new(${a.join(", ")})`;
const rotated = a => `CFrame.Angles(${a.map(n => n === 0 ? 0 : `math.rad(${n})`).join(", ")})`;
const nonzero = a => a?.some(n => n !== 0);
const vectorOrZero = v => nonzero(v) ? vec(v) : "Vector3.zero";
function value(x) {
	if (Array.isArray(x)) return vec(x);
	if (typeof x === "object") return rotated(x.angles);
	if (typeof x === "string" && !/^Enum\.[A-Za-z]+\.[A-Za-z][A-Za-z0-9]*$/.test(x)) throw new Error("invalid enum name");
	return String(x);
}
const limbs = [
	["Head", "Neck", [2, 1, 1], [0, 1.5, 0], true], ["Left Arm", "Left Shoulder", [1, 2, 1], [-1.5, 0, 0], false],
	["Right Arm", "Right Shoulder", [1, 2, 1], [1.5, 0, 0], false], ["Left Leg", "Left Hip", [1, 2, 1], [-0.5, -2, 0], false],
	["Right Leg", "Right Hip", [1, 2, 1], [0.5, -2, 0], false],
];
export const limbNames = limbs.map(l => l[0]);

function walker(w, server) {
	const code = [
		'local model = Instance.new("Model")',
		`local origin = ${vec(w.position)}`,
		"local function limb(name, size, offset, solid)",
		"\treturn PH.part({ Name = name, Size = size, Position = origin + offset, CanCollide = solid }, model)", "end",
		"local function joint(name, a, b)", '\tlocal motor = Instance.new("Motor6D")',
		"\tmotor.Name, motor.Part0, motor.Part1 = name, a, b", "\tmotor.C0 = a.CFrame:ToObjectSpace(b.CFrame)", "\tmotor.Parent = a", "end",
		'local body = limb("HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.zero, false)', "body.RootPriority = 127",
		'local torso = limb("Torso", Vector3.new(2, 2, 1), Vector3.zero, true)', 'joint("RootJoint", body, torso)',
	];
	for (const [part, joint, size, offset, solid] of limbs) if (!w.limbs || w.limbs.includes(part)) {
		code.push(`joint(${quote(joint)}, torso, limb(${quote(part)}, ${vec(size)}, ${vec(offset)}, ${solid}))`);
	}
	code.push('local humanoid = Instance.new("Humanoid")', "humanoid.RigType = Enum.HumanoidRigType.R6",
		`humanoid.WalkSpeed, humanoid.UseJumpPower, humanoid.JumpPower = ${w.speed}, true, ${w.power}`,
		"humanoid.Parent = model", "model.PrimaryPart = body", "model.Parent = workspace");
	if (server) code.push("body:SetNetworkOwner(nil)");
	code.push('PH.trace(body, "body")', 'PH.traceHumanoid(humanoid, "humanoid")', 'PH.watch(humanoid.StateChanged, "state")');
	if (w.move) code.push(`PH.at(${w.start}, function() humanoid:Move(${vec(w.move)}, false) end)`);
	if (w.jump) code.push(`PH.at(${w.jump}, function() humanoid.Jump = true end)`);
	return code;
}

function part(p, groups, server) {
	const classes = { Wedge: "WedgePart", CornerWedge: "CornerWedgePart", Truss: "TrussPart" };
	const fields = [`Name = ${quote(p.id)}`];
	if (classes[p.shape]) fields.push(`ClassName = ${quote(classes[p.shape])}`);
	else if (p.shape !== "Block") fields.push(`Shape = Enum.PartType.${p.shape}`);
	if (p.anchored) fields.push("Anchored = true");
	if (!p.collide) fields.push("CanCollide = false");
	if (!p.touch) fields.push("CanTouch = false");
	if (p.material && p.material !== "Plastic") fields.push(`Material = Enum.Material.${p.material}`);
	if (p.physical) fields.push(`CustomPhysicalProperties = PhysicalProperties.new(${p.physical.join(", ")})`);
	if (groups && (p.id === "floor" || p.id === "body")) fields.push(`CollisionGroup = "Fuzz${p.id === "floor" ? "Floor" : "Body"}"`);
	// Size follows Shape. Changing a ball's shape after giving it a nonuniform size can clamp it.
	const lines = [`local ${p.id} = PH.part({ ${fields.join(", ")} })`, `${p.id}.Size = ${vec(p.size)}`];
	if (nonzero(p.pos) || nonzero(p.angles)) lines.push(`${p.id}.CFrame = CFrame.new(${p.pos.join(", ")})${nonzero(p.angles) ? " * " + rotated(p.angles) : ""}`);
	if (server && !p.anchored) lines.push(`${p.id}:SetNetworkOwner(nil)`);
	if (p.trace) lines.push(`PH.trace(${p.id}, ${quote(p.id)})`);
	if (p.watch && p.touch) lines.push(`PH.watch(${p.id}.Touched, "touch")`, `PH.watch(${p.id}.TouchEnded, "end-touch")`);
	return lines;
}

function link(l) {
	const uses = endpoints(l.className);
	const lines = ["do", `\tlocal c = Instance.new(${quote(l.className)})`];
	if (uses === "parts") lines.push(`\tc.Part0, c.Part1 = ${l.a}, ${l.b}`);
	else if (uses === "target") lines.push(`\tc.Target = ${l.b}`);
	else if (uses !== "body") {
		lines.push(`\tlocal first = Instance.new("Attachment", ${l.a})`);
		if (nonzero(l.offset)) lines.push(`\tfirst.Position = ${vec(l.offset)}`);
		if (nonzero(l.angles)) lines.push(`\tfirst.Orientation = ${vec(l.angles)}`);
		lines.push("\tc.Attachment0 = first");
		if (l.b) lines.push(`\tc.Attachment1 = Instance.new("Attachment", ${l.b})`);
	}
	for (const [k, x] of Object.entries(l.props)) lines.push(`\tc.${k} = ${value(x)}`);
	lines.push(`\tc.Parent = ${l.a}`);
	if (uses === "target") lines.push("\tc:Fire()");
	if (l.switch) lines.push(`\tPH.at(${l.switch.frame}, function() c.Enabled = ${l.switch.enabled} end)`);
	lines.push("end");
	return lines;
}

function endpoint(id) {
	return [`if ${id}:IsDescendantOf(workspace) then`,
		`\tlocal p, v, w = ${id}.Position, ${id}.AssemblyLinearVelocity, ${id}.AssemblyAngularVelocity`,
		`\tPH.note("${id}.motion", string.format("%.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g", p.X, p.Y, p.Z, v.X, v.Y, v.Z, w.X, w.Y, w.Z))`, "end"];
}

export function render(s) {
	const tags = ["fuzz", s.kind.toLowerCase(), ...(s.chaotic ? ["chaotic"] : [])].join(",");
	const header = `-- physics: frames=${s.frames} context=${s.context} tags=${tags} studio-version=0.747`;
	const lines = [`workspace.Gravity = ${s.gravity}`];
	for (const p of s.parts) lines.push(...part(p, s.groups, s.context === "server"));
	for (const l of s.links) lines.push(...link(l));
	for (const p of s.parts) {
		if (nonzero(p.velocity)) lines.push(`${p.id}.AssemblyLinearVelocity = ${vectorOrZero(p.velocity)}`);
		if (nonzero(p.spin)) lines.push(`${p.id}.AssemblyAngularVelocity = ${vectorOrZero(p.spin)}`);
	}
	if (s.walker) lines.push(...walker(s.walker, s.context === "server"));
	if (s.blast) {
		const b = s.blast;
		lines.push(`PH.at(${b.at}, function()`, '\tlocal blast = Instance.new("Explosion")', `\tblast.Position = ${vec(b.position)}`,
			`\tblast.BlastRadius = ${b.radius}`, `\tblast.BlastPressure = ${b.pressure}`,
			`\tblast.DestroyJointRadiusPercent = ${b.jointRadius}`, "\tblast.ExplosionType = Enum.ExplosionType.NoCraters",
			'\tPH.watch(blast.Hit, "hit", function(p) return p.Name end)', "\tblast.Parent = workspace", "end)");
	}
	// Version 1 sampled each body separately before the physics harness reported component errors.
	const watched = s.motionNotes && !s.chaotic ? s.parts.filter(p => p.trace).map(p => p.id) : [];
	if (s.motionNotes && s.walker) watched.push("body");
	const sample = watched.flatMap(endpoint);
	if (!sample.length || s.frames === 1) lines.push("PH.run()", ...sample);
	else {
		lines.push("local lastSample = 0", "local function measureMotion()", "\tlocal frame = PH.frame()",
			"\tif frame == lastSample then return end", "\tlastSample = frame", ...sample.map(l => "\t" + l), "end",
			'local samples = game:GetService("RunService").PostSimulation:Connect(measureMotion)',
			"local ok, problem = pcall(PH.run)", "samples:Disconnect()", "if not ok then error(problem, 0) end", "measureMotion()");
	}
	if (!s.groups) return [header, ...lines, ""].join("\n");
	return [header, 'local groups = game:GetService("PhysicsService")', 'groups:RegisterCollisionGroup("FuzzBody")',
		'groups:RegisterCollisionGroup("FuzzFloor")', "local ok, problem = pcall(function()",
		`\tgroups:CollisionGroupSetCollidable("FuzzBody", "FuzzFloor", ${s.groups.collide})`,
		...lines.map(l => "\t" + l), "end)", 'groups:UnregisterCollisionGroup("FuzzFloor")',
		'groups:UnregisterCollisionGroup("FuzzBody")', "if not ok then error(problem, 0) end", ""].join("\n");
}
