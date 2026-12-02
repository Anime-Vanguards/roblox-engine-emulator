-- physics: frames=210 context=server tags=humanoid,rotation,walking,standing,stepping studio-version=0.747
local V = Vector3.new
local oldGravity = workspace.Gravity
workspace.Gravity = 196.2

local floors = {
	{ "slick100", 0, 100 }, { "grip100", 1.2, 100 },
	{ "slick1", 0, 1 }, { "grip1", 1.2, 1 },
}
local lanes = {}
local turn = V(0.5, 0, -1)

local function makeRig(origin, speed)
	local model = Instance.new("Model")
	local function part(name, size, offset, solid)
		return PH.part({ Name = name, Size = size, Position = origin + offset, CanCollide = solid }, model)
	end
	local function join(name, a, b)
		local motor = Instance.new("Motor6D")
		motor.Name, motor.Part0, motor.Part1 = name, a, b
		motor.C0 = a.CFrame:ToObjectSpace(b.CFrame)
		motor.Parent = a
	end
	local root = part("HumanoidRootPart", V(2, 2, 1), Vector3.zero, false)
	root.RootPriority = 127
	local torso = part("Torso", V(2, 2, 1), Vector3.zero, true)
	join("RootJoint", root, torso)
	join("Neck", torso, part("Head", V(2, 1, 1), V(0, 1.5, 0), true))
	join("Left Shoulder", torso, part("Left Arm", V(1, 2, 1), V(-1.5, 0, 0), false))
	join("Right Shoulder", torso, part("Right Arm", V(1, 2, 1), V(1.5, 0, 0), false))
	join("Left Hip", torso, part("Left Leg", V(1, 2, 1), V(-0.5, -2, 0), false))
	join("Right Hip", torso, part("Right Leg", V(1, 2, 1), V(0.5, -2, 0), false))
	local h = Instance.new("Humanoid")
	h.RigType = Enum.HumanoidRigType.R6
	h.WalkSpeed, h.UseJumpPower, h.JumpPower = speed, true, 50
	h.Parent = model
	model.PrimaryPart = root
	model.Parent = workspace
	root:SetNetworkOwner(nil)
	return root, torso, h
end

local function lane(family, speed, heading, smooth)
	local index = #lanes
	local center = V(136 * (index % 5), 0, 232 * math.floor(index / 5))
	local label = family[1] .. "-" .. speed .. "-" .. heading
	local floor = PH.part({
		Name = "Floor", Anchored = true, Size = V(40, 1, 40), Position = center - V(0, 0.5, 0),
		Material = if smooth then Enum.Material.SmoothPlastic else Enum.Material.Plastic,
		CustomPhysicalProperties = PhysicalProperties.new(0.1, family[2], 1, family[3], if smooth then 1 else 0),
	})
	local root, torso, h = makeRig(center + V(0, 3.1, 0), speed)
	local f, t = floor.CurrentPhysicalProperties, torso.CurrentPhysicalProperties
	PH.note(label .. "-setup", string.format("%.17g %.17g %.17g %.17g %.17g %.17g %.17g %.17g %s %s",
		workspace.Gravity, h.WalkSpeed, root.AssemblyMass, h.HipHeight, f.Friction, f.FrictionWeight,
		t.Friction, t.FrictionWeight, floor.Material.Name, tostring(h.AutoRotate)))
	PH.trace(root, label)
	PH.traceHumanoid(h, label .. "-h")
	table.insert(lanes, { floor = floor, root = root, h = h, name = label, heading = heading })
end

for _, family in floors do
	for _, speed in { 24, 16, 8 } do
		lane(family, speed, "turn", false)
		if family[3] == 100 then lane(family, speed, "straight", false) end
	end
	if family[3] == 100 then lane(family, 16, "idle", false) end
end
lane({ "smooth1", 1.2, 1 }, 16, "turn", true)

local function observe(t, stage)
	local r, h = t.root, t.h
	local v, w, md = r.AssemblyLinearVelocity, r.AssemblyAngularVelocity, h.MoveDirection
	local numbers = { r.CFrame:GetComponents() }
	for _, x in { v.X, v.Y, v.Z, w.X, w.Y, w.Z, md.X, md.Y, md.Z } do
		table.insert(numbers, x)
	end
	local fields = {}
	for _, x in numbers do table.insert(fields, string.format("%.17g", x)) end
	table.insert(fields, h:GetState().Name)
	table.insert(fields, h.FloorMaterial.Name)
	PH.note(t.name .. "-" .. stage, table.concat(fields, " "))
end

PH.at(2, function()
	for _, t in lanes do
		observe(t, "before")
		if t.heading == "turn" then
			t.h:Move(turn, false)
		elseif t.heading == "straight" then
			t.h:Move(-Vector3.zAxis, false)
		end
		observe(t, "after")
	end
end)

-- Keep the source-sized pad for the onset, then extend it so the slowest traction reaches cruise on the same part.
PH.at(18, function()
	for _, t in lanes do t.floor.Size = V(112, 1, 208) end
end)

PH.watch(game:GetService("RunService").PostSimulation, "dt")
PH.run()
workspace.Gravity = oldGravity
