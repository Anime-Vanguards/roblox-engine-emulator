-- physics: frames=48 context=server tags=humanoid,yaw,stepping studio-version=0.747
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
local function trial(label, start, turn, repeatDelay, repeatTurn)
	local c = V(#lanes % 8 * 55, 32, math.floor(#lanes / 8) * 55)
	floorAt("Floor", c - V(0, 0.5, 0), V(52, 1, 52))
	local h, root = makeRig(label, c + V(0, 3, 0), false,
		{ AutomaticScalingEnabled = false, WalkSpeed = 16, AutoRotate = true })
	local t = { label = label, h = h, root = root, goal = 0 }
	table.insert(lanes, t)
	local function command(angle)
		local look = root.CFrame.LookVector
		local heading = math.atan2(-look.X, -look.Z)
		t.goal = heading + math.rad(angle)
		h:Move(V(-math.sin(t.goal), 0, -math.cos(t.goal)))
		PH.note(label .. "-command", string.format("%.9g %.9g %.9g", angle, heading, t.goal))
	end
	PH.at(start, function() command(turn) end)
	if repeatDelay then
		PH.at(start + repeatDelay, function() command(repeatTurn) end)
	end
	if #lanes % 3 == 0 then rs.Heartbeat:Wait() end
end
for quarter = 480, 500 do
	for _, sign in { -1, 1 } do
		trial((if sign < 0 then "left-" else "right-") .. quarter, 6, sign * quarter / 4)
	end
end
for _, start in { 5, 7, 9, 12, 16, 20, 23 } do
	trial("once-" .. start, start, 150)
end
for _, delay in { 4, 8, 12, 14, 15, 16, 20 } do
	trial("large-" .. delay, 6, 150, delay, -150)
end
for _, delay in { 4, 8, 14, 16 } do
	trial("small-" .. delay, 6, 150, delay, -15)
end
for _ = 1, 12 do rs.Heartbeat:Wait() end
PH.at(1, function()
	for _, t in lanes do t.h:Move(-Vector3.zAxis) end
end)
PH.watch(rs.PostSimulation, "attitude", function(dt)
	for _, t in lanes do
		local look = t.root.CFrame.LookVector
		PH.note(t.label, string.format("%.9g %.9g %.9g %s %s",
			math.atan2(-look.X, -look.Z), t.root.AssemblyAngularVelocity.Y, t.goal,
			t.h:GetState().Name, t.h.FloorMaterial.Name))
	end
	return dt
end)
PH.run(48)
