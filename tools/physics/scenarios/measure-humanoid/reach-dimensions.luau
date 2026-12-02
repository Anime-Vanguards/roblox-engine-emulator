-- physics: frames=103 context=server tags=humanoid,floor,reach,dimensions studio-version=0.747
local V = Vector3.new

-- Coordinates are relative to the root. All limbs are plain Parts with fixed Motor6D offsets.
local function makeRig(name, position, fifteen, options, shape)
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
	local r = limb("HumanoidRootPart", shape.root, Vector3.zero)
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
			local shin = limb(side .. "LowerLeg", V(1, 0.85 + shape.leg - 2, 1), V(sign*0.5, -2.275 - (shape.leg - 2) / 2, 0), thigh, side .. "Knee")
			limb(side .. "Foot", V(1, 0.3, 1), V(sign*0.5, -2.85 - (shape.leg - 2), 0), shin, side .. "Ankle")
		end
	else
		local torso = limb("Torso", V(2, 2, 1), Vector3.zero, r, "RootJoint", true)
		limb("Head", V(2, 1, 1), V(0, 1.5, 0), torso, "Neck", true)
		for side, sign in { Left = -1, Right = 1 } do
			limb(side .. " Arm", V(1, 2, 1), V(sign * 1.5, 0, 0), torso, side .. " Shoulder")
			limb(side .. " Leg", V(1, shape.leg, 1), V(sign * 0.5, -1 - shape.leg / 2, 0), torso, side .. " Hip")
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
local profiles = {}
local function profile(label, fifteen, root, leg, target)
	table.insert(profiles, { label = label, fifteen = fifteen, root = root, leg = leg, target = target,
		hip = target - root.Y / 2 - (if fifteen then 0 else leg) })
end
for _, fifteen in { false, true } do
	local prefix = if fifteen then "r15" else "r6"
	profile(prefix .. "-base", fifteen, V(2, 2, 1), 2, 3)
	profile(prefix .. "-target4", fifteen, V(2, 2, 1), 2, 4)
	profile(prefix .. "-short-root", fifteen, V(2, 1, 1), 2, 3)
	profile(prefix .. "-tall-root", fifteen, V(2, 4, 1), 2, 4)
	profile(prefix .. "-wide-root", fifteen, V(4, 2, 2), 2, 3)
	profile(prefix .. "-long-leg", fifteen, V(2, 2, 1), 3, 4)
end
profile("r6-short-leg", false, V(2, 2, 1), 1, 3)
profile("r15-tall-root-low", true, V(2, 4, 1), 2, 3)

local lanes = {}
for _, profile in profiles do
	for _, outward in { false, true } do
		local center = V(#lanes * 15, 32, 0)
		local floor = floorAt("Floor", center - V(0, 0.5, 0), V(13, 1, 18), Enum.Material.Metal)
		local label = profile.label .. (if outward then "-retain" else "-acquire")
		local h, root = makeRig(label, center + V(0, profile.target, 0), profile.fifteen,
			{ HipHeight = profile.hip, AutomaticScalingEnabled = false }, profile)
		local a = Instance.new("Attachment", root)
		local hold = Instance.new("AlignPosition")
		hold.Attachment0 = a
		hold.Mode = Enum.PositionAlignmentMode.OneAttachment
		hold.Position = root.Position
		hold.ApplyAtCenterOfMass = true
		hold.RigidityEnabled = true
		hold.Parent = root
		table.insert(lanes, { label = label, h = h, root = root, floor = floor, cf = floor.CFrame,
			outward = outward, lo = 0, hi = 12 })
		PH.note(label .. "-geometry", string.format("%.6g %.6g %.6g %.6g %.6g %.6g", profile.target,
			root.Size.X, root.Size.Y, root.Size.Z, profile.leg, h.HipHeight))
		if #lanes % 3 == 0 then rs.Heartbeat:Wait() end
	end
end
for _ = 1, 12 do rs.Heartbeat:Wait() end
for round = 1, 10 do
	local start = 2 + 10 * (round - 1)
	PH.at(start, function()
		for _, t in lanes do t.floor.CFrame = t.cf - V(0, if t.outward then 0 else 12, 0) end
	end)
	PH.at(start + 4, function()
		for _, t in lanes do
			t.baseline = t.h.FloorMaterial.Name
			t.mid = (t.lo + t.hi) / 2
			t.floor.CFrame = t.cf - V(0, t.mid, 0)
		end
	end)
	PH.at(start + 9, function()
		for _, t in lanes do
			local material = t.h.FloorMaterial
			if material == Enum.Material.Metal then t.lo = t.mid else t.hi = t.mid end
			local actual = t.root.Position.Y - (t.floor.Position.Y + t.floor.Size.Y / 2)
			PH.note(t.label .. "-bracket", string.format("%d %s %s %.8g %.8g %.8g %.8g %.8g",
				round, t.baseline, material.Name, t.mid, t.lo, t.hi, actual, t.root.AssemblyLinearVelocity.Y))
		end
	end)
end
PH.run(103)
