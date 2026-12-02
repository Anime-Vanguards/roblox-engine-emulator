-- physics: frames=74 context=client tags=humanoid,events,running,climbing,conveyor studio-version=0.747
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

local function floorAt(name, center, size, material)
	return PH.part({ Name = name, Anchored = true, Size = size, Position = center,
		Material = material or Enum.Material.Concrete, TopSurface = Enum.SurfaceType.Smooth,
		BottomSurface = Enum.SurfaceType.Smooth })
end

local rs = game:GetService("RunService")
local phase = "setup"
for _, entry in {
	{ "Stepped", rs.Stepped }, { "PreSimulation", rs.PreSimulation },
	{ "PostSimulation", rs.PostSimulation }, { "Heartbeat", rs.Heartbeat },
} do
	PH.watch(entry[2], "phase-" .. entry[1], function()
		phase = entry[1]
		return phase
	end)
end

local lanes = {}
local function trial(label, kind, delta, trace)
	local c = V(#lanes * 16, 32, 0)
	local floor = floorAt("Floor", c - V(0, 0.5, 0), V(13, 1, 150))
	if kind == "ice" then floor.Material = Enum.Material.Ice end
	if kind == "gentle" then floor.CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 100, 1) end
	local climbing = kind == "climb" or kind == "climb-away" or kind == "climb-jump"
	if climbing then
		PH.part({ ClassName = "TrussPart", Name = "Truss", Anchored = true,
			Size = V(2, 40, 2), Position = c + V(0, 20, -3) })
	end
	local h, root = makeRig(label, c + V(0, 3, 0))
	local function onSpeed(speed)
		local v, sv = root.AssemblyLinearVelocity, floor.AssemblyLinearVelocity
		return string.format("%.9g %s %s %.9g %.9g %.9g %.9g %.9g %.9g",
			speed, phase, h:GetState().Name, v.X, v.Y, v.Z, sv.X, sv.Y, sv.Z)
	end
	PH.watch(h.Running, label .. "-running", onSpeed)
	PH.watch(h.Climbing, label .. "-climbing", onSpeed)
	PH.watch(h.StateChanged, label .. "-state")
	if trace then
		PH.trace(root, label)
		PH.traceHumanoid(h, label .. "-h")
		if kind == "belt" then PH.trace(floor, label .. "-support") end
	end
	table.insert(lanes, { label = label, kind = kind, h = h, root = root, floor = floor, delta = delta, climbing = climbing })
	if #lanes % 3 == 0 then rs.Heartbeat:Wait() end
end
for _, d in { 0.001, 0.01, 0.025, 0.05, 0.1, 0.125, 0.2, 0.249, 0.25, 0.251, 0.375, 0.49, 0.5, 0.51, 0.75, 0.99, 1, 1.01, 2 } do
	trial("step-" .. d, "step", d, d == 0.25 or d == 0.5 or d == 1)
end
for _, d in { 0.025, 0.05, 0.1, 0.25, 0.49, 0.5, 0.51, 0.75, 1, 2 } do
	trial("climb-" .. d, "climb", d, d == 0.5)
end
trial("climb-away", "climb-away", 0, true)
trial("climb-jump", "climb-jump", 0, true)
trial("normal", "normal", 0, true)
trial("ice", "ice", 0, true)
trial("gentle", "gentle", 0, true)
trial("belt", "belt", 0, true)
for _ = 1, 12 do rs.Heartbeat:Wait() end

PH.at(5, function()
	PH.note("command", "first movement or conveyor")
	for _, t in lanes do
		if t.kind == "belt" then
			t.floor.AssemblyLinearVelocity = V(0, 0, -12)
		else
			t.h.WalkSpeed = if t.kind == "step" then t.delta elseif t.kind == "gentle" then 3 else 16
			t.h:Move(-Vector3.zAxis)
		end
	end
end)
PH.at(20, function()
	PH.note("command", "sixteen or conveyor reversal")
	for _, t in lanes do
		if t.kind == "step" then t.h.WalkSpeed = 16 end
		if t.kind == "belt" then t.floor.AssemblyLinearVelocity = V(0, 0, 8) end
	end
end)
PH.at(36, function()
	PH.note("command", "small sustained speed change or walk against conveyor")
	for _, t in lanes do
		if t.kind == "step" then t.h.WalkSpeed = 16 + t.delta end
		if t.kind == "climb" then t.h.WalkSpeed = 16 + t.delta / 0.7 end
		if t.kind == "belt" then
			t.h.WalkSpeed = 8
			t.h:Move(-Vector3.zAxis)
		end
	end
end)
PH.at(49, function()
	PH.note("command", "restore speed or stop conveyor")
	for _, t in lanes do
		if t.kind == "step" or t.kind == "climb" then t.h.WalkSpeed = 16 end
		if t.kind == "belt" then t.floor.AssemblyLinearVelocity = Vector3.zero end
	end
end)
PH.at(59, function()
	PH.note("command", "stop, climb away or jump")
	for _, t in lanes do
		if t.kind == "climb-away" then t.h:Move(Vector3.zAxis)
		elseif t.kind == "climb-jump" then t.h.Jump = true
		else t.h:Move(Vector3.zero) end
	end
end)
for _, frame in { 4, 17, 33, 47, 57, 64, 72 } do
	PH.at(frame, function()
		for _, t in lanes do
			local v = t.root.AssemblyLinearVelocity
			PH.note(t.label .. "-steady", string.format("%.9g %.9g %.9g %.9g %s", t.h.WalkSpeed, v.X, v.Y, v.Z, t.h:GetState().Name))
		end
	end)
end
PH.run(74)
