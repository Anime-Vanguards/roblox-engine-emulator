-- physics: frames=165 context=server tags=humanoid,slope,dimensions studio-version=0.747
local V = Vector3.new

-- Coordinates are relative to the root. All limbs are plain Parts with fixed Motor6D offsets.
local function makeRig(name, position, fifteen, rootSize, hip)
	local m = Instance.new("Model")
	m.Name = name
	local h = Instance.new("Humanoid")
	h.RigType = if fifteen then Enum.HumanoidRigType.R15 else Enum.HumanoidRigType.R6
	h.AutomaticScalingEnabled = false
	h.HipHeight = hip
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
	local r = limb("HumanoidRootPart", rootSize, Vector3.zero)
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

local profiles = {
	{ "standard", V(2, 2, 1), 3 },
	{ "half-depth", V(2, 2, 0.5), 3 },
	{ "double-depth", V(2, 2, 2), 3 },
	{ "half-width", V(1, 2, 1), 3 },
	{ "double-width", V(4, 2, 1), 3 },
	{ "low-hip", V(2, 2, 1), 2.5 },
	{ "high-hip", V(2, 2, 1), 4.5 },
	{ "tall-root", V(2, 3, 1), 3 },
}
local angle, speed = math.rad(30), 2.4
local rs = game:GetService("RunService")
local lane = 0

for _, fifteen in { false, true } do
	for _, profile in profiles do
		lane += 1
		local suffix, size, target = profile[1], profile[2], profile[3]
		local label = (if fifteen then "r15-" else "r6-") .. suffix
		local base = CFrame.new(0, 32, lane * 12)
		PH.part({ Name = "Approach", Anchored = true, Material = Enum.Material.Concrete,
			Size = V(24, 1, 10), CFrame = base * CFrame.new(-12, -0.5, 0) })
		PH.part({ Name = "Ramp", Anchored = true, Material = Enum.Material.Metal,
			Size = V(24, 1, 10), CFrame = base * CFrame.Angles(0, 0, angle) * CFrame.new(12, -0.5, 0) })
		local hip = target - size.Y / 2 - (if fifteen then 0 else 2)
		local start = base:PointToWorldSpace(V(if fifteen then -2.283 else -2.267, target, 0))
		local h, root, rig = makeRig(label, start, fifteen, size, hip)
		rig:PivotTo(CFrame.new(root.Position) * CFrame.Angles(0, -math.pi / 2, 0))
		h.AutoRotate, h.WalkSpeed, h.MaxSlopeAngle = false, speed, 45
		PH.trace(root, label)
		PH.traceHumanoid(h, label .. "-h")
		PH.at(22, function()
			PH.note(label .. "-setup", string.format("%.9g %.9g %.9g %.9g %.9g %.9g %.9g",
				root.Size.X, root.Size.Y, root.Size.Z, h.HipHeight, root.Position.Y - base.Y,
				root.CFrame.LookVector.X, root.AssemblyMass))
		end)
		PH.at(25, function() h:Move(Vector3.xAxis) end)
		if lane % 4 == 0 then rs.Heartbeat:Wait() end
	end
end

PH.watch(rs.PostSimulation, "dt")
PH.run(165)
