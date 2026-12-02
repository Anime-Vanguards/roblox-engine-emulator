-- physics: frames=145 context=client tags=humanoid,step,dimensions studio-version=0.747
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

local groups = {}
local lane = 0
for _, profile in profiles do
	local group = { profile = profile, lo = 0, hi = 4, trials = {} }
	table.insert(groups, group)
	for index = 1, 5 do
		local c = V(0, 32, lane * 13)
		lane += 1
		floorAt("Start", c - V(15, 0.5, 0), V(30, 1, 11))
		local step = floorAt("Riser", c + V(13, 0.5, 0), V(26, 1, 11), Enum.Material.Metal)
		local label = profile.label .. "-" .. index
		local h, root, model = makeRig(label, c + V(-4, profile.target, 0), profile.fifteen,
			{ HipHeight = profile.hip, AutomaticScalingEnabled = false }, profile)
		table.insert(group.trials, { label = label, c = c, h = h, root = root, model = model,
			step = step, origin = model:GetPivot() })
		if lane % 3 == 0 then rs.Heartbeat:Wait() end
	end
end
for _ = 1, 12 do rs.Heartbeat:Wait() end
for round = 1, 3 do
	local start = 2 + (round - 1) * 47
	PH.at(start, function()
		for _, group in groups do
			for i, t in group.trials do
				t.h:Move(Vector3.zero)
				t.model:PivotTo(t.origin)
				t.root.AssemblyLinearVelocity = Vector3.zero
				t.root.AssemblyAngularVelocity = Vector3.zero
				t.height = group.lo + i * (group.hi - group.lo) / 5
				t.step.Size = V(26, t.height, 11)
				t.step.CFrame = CFrame.new(t.c + V(13, t.height / 2, 0))
				t.crossed, t.farthest, t.peak = false, -4, 0
			end
		end
	end)
	PH.at(start + 5, function()
		for _, group in groups do
			for _, t in group.trials do
				t.before = t.root.Position.Y - t.c.Y
				t.h:Move(Vector3.xAxis)
			end
		end
	end)
	for frame = start + 6, start + 45 do
		PH.at(frame, function()
			for _, group in groups do
				for _, t in group.trials do
					local pos = t.root.Position - t.c
					t.farthest = math.max(t.farthest, pos.X)
					t.peak = math.max(t.peak, pos.Y)
					if pos.X > 2.5 and t.h.FloorMaterial == Enum.Material.Metal then t.crossed = true end
				end
			end
		end)
	end
	PH.at(start + 46, function()
		for _, group in groups do
			local lo, hi = group.lo, group.hi
			for _, t in group.trials do
				t.h:Move(Vector3.zero)
				if t.crossed then lo = math.max(lo, t.height) else hi = math.min(hi, t.height) end
				PH.note(t.label .. "-trial", string.format("%d %.8g %s %.8g %.8g %.8g", round, t.height,
					tostring(t.crossed), t.before, t.farthest, t.peak))
			end
			group.lo, group.hi = lo, hi
			PH.note(group.profile.label .. "-bracket", string.format("%d %.8g %.8g", round, lo, hi))
		end
	end)
end
PH.run(145)
