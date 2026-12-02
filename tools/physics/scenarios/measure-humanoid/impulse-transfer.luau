-- physics: frames=137 context=server tags=humanoid,force,support,walk studio-version=0.747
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
local floorSize = V(12, 1, 12)
local function ground(origin, name, size, offset)
	return PH.part({ Name = name, Anchored = true, Material = Enum.Material.Concrete,
		Size = size, Position = origin + offset, TopSurface = Enum.SurfaceType.Smooth,
		BottomSurface = Enum.SurfaceType.Smooth })
end

local function impulse(label, root, delta)
	PH.note(label .. "-before", root.AssemblyLinearVelocity)
	root:ApplyImpulse(delta * root.AssemblyMass)
	PH.note(label .. "-after", root.AssemblyLinearVelocity)
end

local lane = 0
for _, motion in { "ramp", "reverse" } do
	for _, kick in { "control", "along", "across" } do
		lane += 1
		local origin = V(lane * 20, 32, 0)
		local label = motion .. "-" .. kick
		ground(origin, "Floor", V(18, 1, 18), V(0, -0.5, 0))
		local h, root = makeRig(label, origin + V(-2, 3, 0))
		h.AutoRotate = false
		h.WalkSpeed = 2
		PH.trace(root, label)
		PH.traceHumanoid(h, label .. "-h")
		PH.at(15, function() h:Move(Vector3.xAxis) end)
		if motion == "ramp" then
			for i = 1, 4 do PH.at(45 + i, function() h.WalkSpeed = 2 + i end) end
		else
			PH.at(48, function() h:Move(-Vector3.xAxis) end)
			PH.at(49, function() h.WalkSpeed = 3 end)
		end
		PH.at(49, function()
			local delta = if kick == "along" then V(3, 0, 0) elseif kick == "across" then V(0, 0, 3) else Vector3.zero
			PH.note(label .. "-drive", string.format("%.9g %.9g %.9g %s",
				h.WalkSpeed, h.MoveDirection.X, root.AssemblyMass, h.FloorMaterial.Name))
			impulse(label, root, delta)
		end)
		PH.at(63, function() h:Move(Vector3.zero) end)
	end
end

local plates = {}
for _, support in { "anchored", "equal", "heavy" } do
	for _, kick in { "control", "up", "side" } do
		lane += 1
		local origin = V(lane * 20, 32, 30)
		local label = support .. "-" .. kick
		local base = ground(origin, "Bearing", V(15, 1, 15), V(0, -1.5, 0))
		base.CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 100, 1)
		local plate = ground(origin, "Plate", floorSize, V(0, -0.5, 0))
		local h, root, model = makeRig(label, origin + V(0, 3, 0))
		local ratio = if support == "heavy" then 4 else 1
		local density = ratio * root.AssemblyMass / (floorSize.X * floorSize.Y * floorSize.Z)
		plate.CustomPhysicalProperties = PhysicalProperties.new(density, 0.7, 0, 0.3, 1)
		local delta = if kick == "up" then V(0, 10, 0) elseif kick == "side" then V(10, 0, 0) else Vector3.zero
		PH.trace(root, label)
		PH.trace(plate, label .. "-plate")
		PH.traceHumanoid(h, label .. "-h")
		table.insert(plates, { label = label, h = h, root = root, model = model, origin = model:GetPivot(),
			plate = plate, plateOrigin = plate.CFrame, base = base, mobile = support ~= "anchored", delta = delta })
	end
end

local function releasePlates()
	for _, t in plates do
		if t.mobile then
			t.plate.Anchored = false
			t.plate:SetNetworkOwner(nil)
		end
	end
end
local function kickRiders()
	for _, t in plates do
		local v = t.plate.AssemblyLinearVelocity
		PH.note(t.label .. "-support", string.format("%.9g %.9g %.9g %s %s %.9g %.9g %.9g",
			workspace.Gravity, t.root.AssemblyMass, t.plate:GetMass(), t.h:GetState().Name,
			t.h.FloorMaterial.Name, v.X, v.Y, v.Z))
		impulse(t.label, t.root, t.delta)
	end
end

PH.at(20, releasePlates)
PH.at(49, kickRiders)
PH.at(73, function()
	workspace.Gravity = 0
	for _, t in plates do
		t.plate.Anchored = true
		t.base.Position -= V(0, 24, 0)
		t.plate.CFrame = t.plateOrigin
		t.plate.AssemblyLinearVelocity = Vector3.zero
		t.plate.AssemblyAngularVelocity = Vector3.zero
		t.model:PivotTo(t.origin)
		t.root.AssemblyLinearVelocity = Vector3.zero
		t.root.AssemblyAngularVelocity = Vector3.zero
	end
end)
PH.at(99, releasePlates)
PH.at(117, kickRiders)
local rs = game:GetService("RunService")
for _ = 1, 3 do rs.Heartbeat:Wait() end
PH.watch(rs.PostSimulation, "dt")
PH.run(137)
workspace.Gravity = gravity
