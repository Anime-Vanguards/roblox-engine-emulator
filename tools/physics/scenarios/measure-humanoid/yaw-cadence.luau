-- physics: frames=41 context=server tags=humanoid,yaw,autorotate studio-version=0.747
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

local rs = game:GetService("RunService")
local lanes = {}
local function trial(label, fifteen, cruise, angle, spin, trace)
	local c = V((#lanes % 8) * 55, 32, math.floor(#lanes / 8) * 55)
	floorAt("Floor", c - V(0, 0.5, 0), V(52, 1, 52))
	local h, root = makeRig(label, c + V(0, 3, 0), fifteen, {
		HipHeight = if fifteen then 2 else 0, AutomaticScalingEnabled = false, WalkSpeed = 16, AutoRotate = true })
	local rad = math.rad(angle)
	local goal = if math.abs(angle) == 180 then Vector3.zAxis else V(math.sin(rad), 0, -math.cos(rad))
	table.insert(lanes, { label = label, h = h, root = root, cruise = cruise, angle = angle, spin = spin, goal = goal })
	if trace then
		PH.trace(root, label)
		PH.traceHumanoid(h, label .. "-h")
	end
	if #lanes % 3 == 0 then rs.Heartbeat:Wait() end
end
for _, angle in { 90, 100, 110, 120, 125, 130, 135, 140, 145, 150, 155, 160, 165, 170, 175, 179, 180 } do
	trial("rest-" .. angle, false, false, angle, 0, angle == 90 or angle == 135 or angle == 180)
	trial("cruise-" .. angle, false, true, angle, 0, angle == 90 or angle == 135 or angle == 180)
end
for _, angle in { 90, 135, 165, 180 } do trial("r15-" .. angle, true, false, angle, 0, true) end
for _, spin in { -32, -24, -16, -12, -8, -4, 0, 4, 8, 12, 16, 24, 32 } do
	trial("fixed-" .. spin, false, true, 0, spin, spin == 12 or spin == 24)
end
for _, spin in { -24, -12, 0, 12, 24 } do trial("right-" .. spin, false, true, 90, spin, false) end
for _ = 1, 12 do rs.Heartbeat:Wait() end
local function sample(t)
	local dir, v = t.root.CFrame.LookVector, t.root.AssemblyLinearVelocity
	return string.format("%.9g %.9g %.9g %.9g %.9g %s %s", math.atan2(-dir.X, -dir.Z),
		t.root.AssemblyAngularVelocity.Y, v.X, v.Y, v.Z, t.h:GetState().Name, t.h.FloorMaterial.Name)
end
PH.at(2, function()
	for _, t in lanes do if t.cruise then t.h:Move(-Vector3.zAxis) end end
end)
PH.at(14, function()
	for _, t in lanes do
		PH.note(t.label .. "-before", sample(t))
		if t.spin ~= 0 then t.root.AssemblyAngularVelocity = V(0, t.spin, 0) end
		t.h:Move(t.goal)
		PH.note(t.label .. "-command", sample(t))
	end
end)
PH.watch(rs.PostSimulation, "attitude", function(dt)
	if PH.frame() >= 10 then
		for _, t in lanes do PH.note(t.label, sample(t)) end
	end
	return dt
end)
PH.run(41)
