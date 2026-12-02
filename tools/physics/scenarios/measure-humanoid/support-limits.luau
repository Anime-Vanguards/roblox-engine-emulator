-- physics: frames=253 context=server tags=humanoid,floor,step studio-version=0.747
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

-- Sample across both local axes after removing a wide support. Stagger rig construction.
local pads = {}
for k, fifteen in { false, true } do
	local first = 1 + (k - 1) * 70
	for xi, dx in { -0.8, -0.4, 0, 0.4, 0.8 } do
		for zi, dz in { -0.4, -0.2, 0, 0.2, 0.4 } do
			local j = (xi - 1) * 5 + zi
			PH.at(first + j - 1, function()
				local c = V(xi * 13, 32, zi * 13)
				local initial = floorAt("Floor", c - V(0, 0.5, 0), V(10, 1, 10))
				local catch = floorAt("Catch", c - V(0, 8.5, 0), V(10, 1, 10), Enum.Material.Brick)
				local name = (if fifteen then "r15" else "r6") .. "-" .. dx .. "-" .. dz
				local h, r, model = makeRig(name, c + V(0, 3, 0), fifteen, {
					HipHeight = if fifteen then 2 else 0, AutomaticScalingEnabled = false })
				pads[j] = { h = h, r = r, model = model, c = c, initial = initial, catch = catch,
					name = name, offset = V(dx, -0.1, dz) }
			end)
		end
	end
	PH.at(first + 36, function()
		for _, t in pads do
			t.initial:Destroy()
			t.pad = floorAt("Pad", t.c + t.offset, V(0.08, 0.2, 0.08), Enum.Material.Metal)
		end
	end)
	for _, delay in { 2, 8, 24 } do
		PH.at(first + 36 + delay, function()
			for _, t in pads do
				local p = t.r.Position - t.c
				PH.note(t.name, string.format("%d %s %s %.6g %.6g %.6g", delay, t.h.FloorMaterial.Name,
					t.h:GetState().Name, p.X, p.Y, p.Z))
			end
		end)
	end
	PH.at(first + 64, function()
		for _, t in pads do t.model:Destroy() t.pad:Destroy() t.catch:Destroy() end
		table.clear(pads)
	end)
end

local steps = {}
for j, height in { 1.99, 2, 2.005, 2.01, 2.02, 2.04, 2.06, 2.08, 2.1, 2.125, 2.15, 2.175, 2.2, 2.225, 2.24, 2.25 } do
	PH.at(141 + j, function()
		local c = V(0, 32, j * 12)
		floorAt("Start", c - V(15, 0.5, 0), V(30, 1, 10))
		floorAt("Step", c + V(40, height / 2, 0), V(80, height, 10), Enum.Material.Metal)
		local h, r = makeRig("Walker", c + V(-6, 3, 0), false, { AutomaticScalingEnabled = false })
		steps[j] = { h = h, r = r, height = height, crossed = false, maxX = -6, maxY = 3 }
	end)
end
PH.at(182, function()
	for _, t in steps do t.h:Move(Vector3.xAxis) end
end)
for frame = 183, 250 do
	PH.at(frame, function()
		for _, t in steps do
			local p = t.r.Position
			t.maxX = math.max(t.maxX, p.X)
			t.maxY = math.max(t.maxY, p.Y - 32)
			if p.X > 3 and t.h.FloorMaterial == Enum.Material.Metal then t.crossed = true end
		end
	end)
end
PH.at(251, function()
	for _, t in steps do
		t.h:Move(Vector3.zero)
		PH.note("step-" .. t.height, string.format("%s %.7g %.7g", tostring(t.crossed), t.maxX, t.maxY))
	end
end)
PH.watch(game:GetService("RunService").PostSimulation, "dt")
PH.run(253)
