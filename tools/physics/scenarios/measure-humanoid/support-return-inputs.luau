-- physics: frames=288 context=server tags=humanoid,standing,forces,gravity studio-version=0.747
local V = Vector3.new
local initialGravity = workspace.Gravity
workspace.Gravity = 0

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
local top = 32
local function lane(action, excess, velocity, second)
	local index = #lanes
	local name = string.format("%s-%d-%d", action, math.round(excess * 100), velocity)
	if second ~= nil then name ..= "-to-" .. second end
	local center = V(16 * (index % 8), top, 16 * math.floor(index / 8))
	local base = if action == "floor" then excess else 0
	local hip = if action == "lower" then excess else 0
	local floor = PH.part({ Name = "Floor", Anchored = true, Size = V(12, 1, 12),
		Position = center + V(0, base - 0.5, 0), Material = Enum.Material.Concrete })
	local h, root, model = makeRig(name, center + V(0, 3 + hip + base, 0), 16)
	h.HipHeight = hip
	table.insert(lanes, { name = name, action = action, excess = excess, velocity = velocity, second = second,
		center = center, base = base, hip = hip, floor = floor, h = h, root = root, model = model })
	PH.trace(root, name)
	PH.traceHumanoid(h, name .. "-h")
end

for _, speed in { 0, 1, 2, 4, 8, 10, 14 } do lane("velocity", 0, speed) end
for _, excess in { 0.02, 0.1, 0.3 } do
	for _, speed in { 0, 2, 6 } do
		for _, action in { "pivot", "lower", "floor" } do lane(action, excess, speed) end
	end
end
for _, rise in { 0.1, 0.2, 0.4 } do lane("rise", rise, 0) end
for _, speed in { -2, 2, 6 } do lane("rise", 0.2, speed) end
for _, second in { -2, 0, 2, 4, 6, 7.75, 8, 10 } do lane("brake", 0, 8, second) end

local function observe(t, tag)
	local r, h = t.root, t.h
	PH.note(t.name .. "-" .. tag, string.format("%.17g %.17g %.17g %.17g %.17g %s %s",
		workspace.Gravity, r.Position.Y, r.AssemblyLinearVelocity.Y, h.HipHeight,
		t.floor.Position.Y + t.floor.Size.Y / 2, h:GetState().Name, h.FloorMaterial.Name))
end
local function reset(t)
	t.floor.Position = t.center + V(0, t.base - 0.5, 0)
	t.h.HipHeight = t.hip
	t.model:PivotTo(CFrame.new(t.center + V(0, 3 + t.base + t.hip, 0)))
	t.root.AssemblyLinearVelocity = Vector3.zero
	t.root.AssemblyAngularVelocity = Vector3.zero
end

for i, gravity in { 0, 24, 96, 196.2 } do
	local first = (i - 1) * 72
	PH.at(first, function()
		workspace.Gravity = gravity
		if first > 0 then
			for _, t in lanes do reset(t) end
		end
	end)
	PH.at(first + 36, function()
		for _, t in lanes do
			observe(t, "before")
			if t.action == "pivot" then
				t.model:PivotTo(t.model:GetPivot() + V(0, t.excess, 0))
			elseif t.action == "lower" then
				t.h.HipHeight = 0
			elseif t.action == "floor" then
				t.floor.Position = t.center - V(0, 0.5, 0)
			elseif t.action == "rise" then
				t.h.HipHeight = t.excess
			end
			t.root.AssemblyLinearVelocity = V(0, t.velocity, 0)
			observe(t, "input")
		end
	end)
	PH.at(first + 39, function()
		for _, t in lanes do
			if t.second ~= nil then
				observe(t, "before-second")
				t.root.AssemblyLinearVelocity = V(0, t.second, 0)
				observe(t, "second")
			end
		end
	end)
end
PH.watch(game:GetService("RunService").PostSimulation, "dt")
PH.run()
workspace.Gravity = initialGravity

