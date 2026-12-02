-- physics: frames=128 context=server tags=humanoid,rotation,walking,standing,stepping studio-version=0.747
local V = Vector3.new
local initialGravity = workspace.Gravity
workspace.Gravity = 196.2

local function makeRig(name, position, speed)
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
	h.WalkSpeed = speed
	h.Parent = m
	m.Parent = workspace
	if game:GetService("RunService"):IsServer() then root:SetNetworkOwner(nil) end
	return h, root, m
end

local lanes = {}
local count = 0
local turn = V(0.5, 0, -1).Unit

local function lane(name, speed, magnitude, lowGravity)
	local index = count
	count += 1
	local y = if lowGravity then 32 else 0
	local c = V(80 * (index % 7), y, 80 * math.floor(index / 7))
	local props = { Name = "Floor", Anchored = true, Position = c - V(0, 0.5, 0),
		Size = V(64, 1, 64), Material = if lowGravity then Enum.Material.Concrete else Enum.Material.Plastic }
	if not lowGravity then props.CustomPhysicalProperties = PhysicalProperties.new(0.1, 1.2, 1, 100, 0) end
	local floor = PH.part(props)
	local h, root, model = makeRig(name, c + V(0, if lowGravity then 3 else 3.1, 0), speed)
	local t = { name = name, h = h, root = root, model = model, floor = floor, magnitude = magnitude }
	table.insert(lanes, t)
	PH.trace(root, name)
	PH.traceHumanoid(h, name .. "-h")
	PH.note(name .. "-setup", string.format("%.17g %.17g %.17g %.17g %.17g %s",
		workspace.Gravity, speed, magnitude, c.Y, root.AssemblyMass, floor.Material.Name))
	return t
end

local function observe(t, tag)
	local r, h = t.root, t.h
	local v, w, md = r.AssemblyLinearVelocity, r.AssemblyAngularVelocity, h.MoveDirection
	PH.note(t.name .. "-" .. tag, string.format("%.17g %.17g %.17g %.17g %.17g %.17g %.17g %.17g %.17g %.17g %.17g %s %s",
		h.WalkSpeed, h.HipHeight, r.Position.Y, v.X, v.Y, v.Z, w.X, w.Y, w.Z, md.X, md.Z,
		h:GetState().Name, h.FloorMaterial.Name))
end

for _, speed in { 16, 16.25, 16.5, 17, 18, 19, 19.5, 20, 20.5, 21, 22, 23, 24 } do
	lane("full-" .. speed, speed, 1, false)
end
for _, settings in { { 24, 16 }, { 24, 20 }, { 32, 16 }, { 32, 20 }, { 32, 24 }, { 32, 0 } } do
	local limit, target = settings[1], settings[2]
	lane("analog-" .. limit .. "-" .. target, limit, target / limit, false)
end
local timed = {}
for _, speed in { 16, 24 } do
	table.insert(timed, lane("hold-" .. speed, speed, 1, false))
end
for _, at in { 6, 14, 24 } do
	for _, action in { "stop", "limit" } do
		local t = lane(action .. "-" .. at, 24, 1, false)
		t.action, t.at = action, at
		table.insert(timed, t)
	end
end

PH.at(2, function()
	for _, t in lanes do
		observe(t, "before")
		t.h:Move(turn * t.magnitude, false)
		observe(t, "after")
	end
end)
for _, at in { 6, 14, 24 } do
	PH.at(at, function()
		for _, t in timed do
			if t.at ~= at then continue end
			observe(t, "before-change")
			if t.action == "stop" then t.h:Move(Vector3.zero, false) else t.h.WalkSpeed = 16 end
			observe(t, "after-change")
		end
	end)
end
-- The same small perturbations keep the position group observable on stopped, cruising and unmodified controls.
for i, frame in { 5, 11, 17, 23, 29, 35, 41, 47 } do
	PH.at(frame, function()
		for _, t in timed do t.h.HipHeight = if i % 2 == 1 then 0.04 else 0 end
	end)
end
PH.at(56, function()
	for _, t in lanes do
		t.model:Destroy()
		t.floor:Destroy()
	end
	table.clear(lanes)
end)

PH.at(58, function()
	workspace.Gravity = 24
	for _, moving in { false, true } do
		for i, rise in { 0, 0.1, 0.2, 0.4 } do
			local name = (if moving then "walking-" else "idle-") .. i
			local t = lane(name, 16, if moving then 1 else 0, true)
			t.rise = rise
		end
	end
end)
PH.at(72, function()
	for _, t in lanes do t.h:Move(-Vector3.zAxis * t.magnitude, false) end
end)
PH.at(92, function()
	for _, t in lanes do
		observe(t, "before-rise")
		t.h.HipHeight = t.rise
		observe(t, "after-rise")
	end
end)
PH.watch(game:GetService("RunService").PostSimulation, "dt")
PH.run()
workspace.Gravity = initialGravity
