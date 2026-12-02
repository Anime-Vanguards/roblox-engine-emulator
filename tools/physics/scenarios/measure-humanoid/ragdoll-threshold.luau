-- physics: frames=42 context=server tags=humanoid,ragdoll,state,motion studio-version=0.747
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
local cohort = {}
local function trial(label, linear, spin, hasFloor)
	local c = V(#cohort * 12, 32, 0)
	if hasFloor then
		floorAt("Floor", c - V(0, 0.5, 0), V(10, 1, 12), Enum.Material.Metal)
	end
	local h, root = makeRig(label, c + V(0, 3, 0))
	local a = Instance.new("Attachment", root)
	local v = Instance.new("LinearVelocity")
	v.Attachment0 = a
	v.RelativeTo = Enum.ActuatorRelativeTo.World
	v.ForceLimitsEnabled = false
	v.VectorVelocity = linear
	v.Parent = root
	local w = Instance.new("AngularVelocity")
	w.Attachment0 = a
	w.RelativeTo = Enum.ActuatorRelativeTo.World
	w.MaxTorque = 1e8
	w.AngularVelocity = spin
	w.Parent = root
	table.insert(cohort, { label = label, h = h, r = root, linear = v, angular = w })
	PH.watch(h.StateChanged, label .. "-state")
	if #cohort % 3 == 0 then rs.Heartbeat:Wait() end
end
for _, speed in { 0, 0.95, 0.99, 1, 1.005, 1.01, 1.05, 1.1, 1.25, 1.5, 1.75, 1.99, 2 } do
	trial("linear-" .. speed, V(speed, 0, 0), Vector3.zero, true)
	if speed > 0 then trial("angular-" .. speed, Vector3.zero, V(0, speed, 0), true) end
end
trial("linear-diagonal", V(0.8, 0, 0.8), Vector3.zero, true)
trial("angular-diagonal", Vector3.zero, V(0.8, 0.8, 0), true)
trial("combined", V(0.8, 0, 0), V(0, 0.8, 0), true)
trial("unsupported-idle", Vector3.zero, Vector3.zero, false)
trial("unsupported-moving", V(0.5, 0, 0), Vector3.zero, false)
for _ = 1, 12 do rs.Heartbeat:Wait() end
PH.at(7, function()
	for _, t in cohort do t.h:ChangeState(Enum.HumanoidStateType.Ragdoll) end
end)
PH.at(30, function()
	for _, t in cohort do
		t.linear.Enabled = false
		t.angular.Enabled = false
	end
end)
for _, frame in { 7, 8, 9, 10, 12, 16, 24, 28, 33, 40 } do
	PH.at(frame, function()
		for _, t in cohort do
			local v, w = t.r.AssemblyLinearVelocity, t.r.AssemblyAngularVelocity
			PH.note(t.label, string.format("%s %s %.8g %.8g %.8g %.8g %.8g %.8g", t.h:GetState().Name,
				t.h.FloorMaterial.Name, v.X, v.Y, v.Z, w.X, w.Y, w.Z))
		end
	end)
end
PH.watch(rs.PostSimulation, "dt")
PH.run(42)
