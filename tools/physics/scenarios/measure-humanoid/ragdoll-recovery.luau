-- physics: frames=174 context=server tags=humanoid,states,ragdoll,recovery studio-version=0.747
local V = Vector3.new

-- Coordinates are relative to the root. All limbs are plain Parts with fixed Motor6D offsets.
local function makeRig(name, position, fifteen, options)
	local m = Instance.new("Model")
	m.Name = name
	local h = Instance.new("Humanoid")
	h.RigType = if fifteen then Enum.HumanoidRigType.R15 else Enum.HumanoidRigType.R6
	for key, value in options or {} do
		h[key] = value
	end
	local function limb(label, size, offset, parent, joint, collides)
		local p = PH.part({ Name = label, Size = size, CFrame = CFrame.new(position + offset),
			CanCollide = collides == true, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }, m)
		if parent then
			local j = Instance.new("Motor6D")
			j.Name, j.Part0, j.Part1 = joint, parent, p
			j.C0 = parent.CFrame:ToObjectSpace(p.CFrame)
			j.Parent = parent
		end
		return p
	end
	local r = limb("HumanoidRootPart", V(2, 2, 1), Vector3.zero)
	r.RootPriority = 127
	if fifteen then
		local lower = limb("LowerTorso", V(2, 0.6, 1), V(0, -0.7, 0), r, "Root", true)
		local upper = limb("UpperTorso", V(2, 1.4, 1), V(0, 0.3, 0), lower, "Waist", true)
		limb("Head", V(2, 1, 1), V(0, 1.5, 0), upper, "Neck", true)
		for side, sign in { Left = -1, Right = 1 } do
			local arm = limb(side .. "UpperArm", V(1, 0.9, 1), V(sign*1.5, 0.55, 0), upper, side .. "Shoulder")
			local fore = limb(side .. "LowerArm", V(1, 0.8, 1), V(sign*1.5, -0.3, 0), arm, side .. "Elbow")
			limb(side .. "Hand", V(1, 0.3, 1), V(sign*1.5, -0.85, 0), fore, side .. "Wrist")
			local thigh = limb(side .. "UpperLeg", V(1, 0.85, 1), V(sign*0.5, -1.425, 0), lower, side .. "Hip")
			local shin = limb(side .. "LowerLeg", V(1, 0.85, 1), V(sign*0.5, -2.275, 0), thigh, side .. "Knee")
			limb(side .. "Foot", V(1, 0.3, 1), V(sign*0.5, -2.85, 0), shin, side .. "Ankle")
		end
	else
		local torso = limb("Torso", V(2, 2, 1), Vector3.zero, r, "RootJoint", true)
		limb("Head", V(2, 1, 1), V(0, 1.5, 0), torso, "Neck", true)
		for side, sign in { Left = -1, Right = 1 } do
			limb(side .. " Arm", V(1, 2, 1), V(sign * 1.5, 0, 0), torso, side .. " Shoulder")
			limb(side .. " Leg", V(1, 2, 1), V(sign * 0.5, -2, 0), torso, side .. " Hip")
		end
	end
	m.PrimaryPart = r
	h.Parent = m
	m.Parent = workspace
	if game:GetService("RunService"):IsServer() then
		r:SetNetworkOwner(nil)
	end
	return h, r, m
end

local function floorAt(name, center, size, material)
	return PH.part({ Name = name, Anchored = true, Size = size, Position = center,
		Material = material or Enum.Material.Concrete, TopSurface = Enum.SurfaceType.Smooth,
		BottomSurface = Enum.SurfaceType.Smooth })
end

local function watch(h, r, name)
	PH.trace(r, name)
	PH.traceHumanoid(h, name .. "-h")
	PH.watch(h.StateChanged, name .. "-state")
end

local lane = 0
local function trial(label, speed, kind, value)
	lane += 1
	local c = V(0, 32, lane * 14)
	local floor = floorAt("Floor", c - V(0, 0.5, 0), V(420, 1, 12))
	local h, r = makeRig(label, c + V(0, 3, 0), false, { WalkSpeed = speed })
	watch(h, r, label)
	if kind == "ice" then floor.CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 100, 1) end
	if speed > 0 then PH.at(15, function() h:Move(Vector3.xAxis) end) end
	local drive
	if kind == "linear" or kind == "angular" then
		local attachment = Instance.new("Attachment", r)
		if kind == "linear" then
			drive = Instance.new("LinearVelocity")
			drive.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
			drive.LineDirection = Vector3.xAxis
			drive.LineVelocity = value
			drive.ForceLimitsEnabled = false
		else
			drive = Instance.new("AngularVelocity")
			drive.AngularVelocity = V(0, value, 0)
			drive.MaxTorque = 1e6
		end
		drive.RelativeTo = Enum.ActuatorRelativeTo.World
		drive.Attachment0 = attachment
		drive.Enabled = false
		drive.Parent = r
		PH.at(27, function() drive.Enabled = true end)
		PH.at(105, function() drive.Enabled = false end)
	end
	PH.at(42, function()
		if kind == "air" then
			h.Parent:PivotTo(h.Parent:GetPivot() + V(0, 26, 0))
			r.AssemblyLinearVelocity = V(speed, value, 0)
		elseif kind == "tilt" then
			r.CFrame *= CFrame.Angles(0, 0, math.rad(value))
		end
		h:ChangeState(Enum.HumanoidStateType.Ragdoll)
	end)
	if kind == "stop" then PH.at(43, function() h:Move(Vector3.zero) end) end
end
for _, v in { 0, 2, 4, 8, 16, 32 } do trial("walk-" .. v, v, "walk", 0) end
trial("stop", 16, "stop", 0)
trial("ice", 16, "ice", 0)
for _, v in { 0.1, 0.25, 0.5, 1, 2, 4, 8, 16 } do trial("translate-" .. v, 0, "linear", v) end
for _, v in { 0.1, 0.5, 1, 2, 4 } do trial("spin-" .. v, 0, "angular", v) end
trial("air-still", 0, "air", 0)
trial("air-rise", 16, "air", 35)
trial("tilt-45", 0, "tilt", 45)
trial("tilt-90", 0, "tilt", 90)
local rs = game:GetService("RunService")
for _ = 1, 3 do rs.Heartbeat:Wait() end
PH.watch(rs.PostSimulation, "dt")
PH.run(174)
