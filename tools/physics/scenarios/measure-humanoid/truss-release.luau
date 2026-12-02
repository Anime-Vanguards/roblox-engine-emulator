-- physics: frames=188 context=server tags=humanoid,climbing,jump,gravity studio-version=0.747
local V = Vector3.new

local function makeRig(name, position)
	local m = Instance.new("Model")
	m.Name = name
	local function limb(label, size, offset, parent, joint)
		local part = PH.part({ Name = label, Size = size, Position = position + offset,
			CanCollide = label == "Torso" or label == "Head",
			TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }, m)
		if parent then
			local motor = Instance.new("Motor6D")
			motor.Name, motor.Part0, motor.Part1 = joint, parent, part
			motor.C0 = parent.CFrame:ToObjectSpace(part.CFrame)
			motor.Parent = parent
		end
		return part
	end
	local root = limb("HumanoidRootPart", V(2, 2, 1), Vector3.zero)
	root.RootPriority = 127
	local torso = limb("Torso", V(2, 2, 1), Vector3.zero, root, "RootJoint")
	limb("Head", V(2, 1, 1), V(0, 1.5, 0), torso, "Neck")
	for _, sign in { -1, 1 } do
		local side = if sign < 0 then "Left" else "Right"
		limb(side .. " Arm", V(1, 2, 1), V(sign * 1.5, 0, 0), torso, side .. " Shoulder")
		limb(side .. " Leg", V(1, 2, 1), V(sign * 0.5, -2, 0), torso, side .. " Hip")
	end
	m.PrimaryPart = root
	local h = Instance.new("Humanoid")
	h.RigType = Enum.HumanoidRigType.R6
	h.Parent = m
	m.Parent = workspace
	if game:GetService("RunService"):IsServer() then root:SetNetworkOwner(nil) end
	return h, root, m
end

local gravity = workspace.Gravity
local trials = {}
local settings = {
	{ "power50-up", 16, true, 50, 1 },
	{ "power30-up", 16, true, 30, 1 },
	{ "height3-up", 16, false, 3, 1 },
	{ "height7-up", 16, false, 7.2, 1 },
	{ "power50-down", 16, true, 50, -1 },
	{ "power50-stop", 16, true, 50, 0 },
	{ "power50-slow", 8, true, 50, 1 },
}
for _, face in { "z", "x" } do
	local outward = if face == "z" then Vector3.zAxis else Vector3.xAxis
	for _, config in settings do
		local suffix, walkSpeed, usePower, setting, direction = table.unpack(config)
		local label = face .. "-" .. suffix
		local center = V((#trials + 1) * 18, 32, 0)
		PH.part({ Name = "Floor", Anchored = true, Size = V(16, 1, 16),
			Position = center - V(0, 0.5, 0), Material = Enum.Material.Concrete })
		PH.part({ ClassName = "TrussPart", Name = "Truss", Anchored = true,
			Size = V(2, 32, 2), Position = center + V(0, 16, 0) })
		local start = center + outward * 2.8 + V(0, 3, 0)
		local h, root, model = makeRig(label, start)
		local origin = CFrame.lookAt(start, start - outward)
		model:PivotTo(origin)
		h.WalkSpeed = walkSpeed
		h.UseJumpPower = usePower
		if usePower then h.JumpPower = setting else h.JumpHeight = setting end
		PH.trace(root, label)
		PH.traceHumanoid(h, label .. "-h")
		PH.watch(h.StateChanged, label .. "-state")
		table.insert(trials, { label = label, h = h, root = root, model = model,
			origin = origin, inward = -outward, direction = direction })
	end
end

for round, g in { 196.2, 98.1, 392.4 } do
	local first = 2 + (round - 1) * 64
	PH.at(first, function()
		workspace.Gravity = g
		for _, t in trials do
			t.h:Move(Vector3.zero)
			t.h.Jump = false
			t.model:PivotTo(t.origin)
			t.root.AssemblyLinearVelocity = Vector3.zero
			t.root.AssemblyAngularVelocity = Vector3.zero
		end
	end)
	PH.at(first + 6, function()
		for _, t in trials do t.h:Move(t.inward) end
	end)
	PH.at(first + 39, function()
		for _, t in trials do t.h:Move(t.inward * t.direction) end
	end)
	PH.at(first + 46, function()
		for _, t in trials do
			local h, root = t.h, t.root
			local v = root.AssemblyLinearVelocity
			PH.note(t.label .. "-launch", string.format("%.9g %s %s %.9g %.9g %.9g %.9g %.9g %.9g %.9g",
				workspace.Gravity, h:GetState().Name, tostring(h.UseJumpPower), h.JumpPower, h.JumpHeight,
				h.WalkSpeed, root.AssemblyMass, v.X, v.Y, v.Z))
			h.Jump = true
		end
	end)
end
local rs = game:GetService("RunService")
for _ = 1, 3 do rs.Heartbeat:Wait() end
PH.watch(rs.PostSimulation, "dt")
PH.run(188)
workspace.Gravity = gravity
