-- physics: frames=75 context=server tags=humanoid,floor,step studio-version=0.747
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

-- Settle independent pad and step lanes before the measurement window.
local rs = game:GetService("RunService")
local pads = {}
for k, fifteen in { false, true } do
	for xi, dx in { -0.8, -0.4, 0, 0.4, 0.8 } do
		for zi, dz in { -0.4, -0.2, 0, 0.2, 0.4 } do
			local c = V(150 + (k - 1) * 80 + xi * 13, 32, zi * 13)
			local initial = floorAt("Floor", c - V(0, 0.5, 0), V(10, 1, 10))
			floorAt("Catch", c - V(0, 8.5, 0), V(10, 1, 10), Enum.Material.Brick)
			local name = (if fifteen then "r15" else "r6") .. "-" .. dx .. "-" .. dz
			local h, r = makeRig(name, c + V(0, 3, 0), fifteen, {
				HipHeight = if fifteen then 2 else 0, AutomaticScalingEnabled = false })
			local j = (xi - 1) * 5 + zi
			table.insert(pads, { h = h, r = r, c = c, initial = initial, name = name,
				position = c + V(dx, -0.1, dz), switch = 3 + j })
			if zi % 2 == 0 then rs.Heartbeat:Wait() end
		end
	end
end
for _, t in pads do
	PH.at(t.switch, function()
		t.initial:Destroy()
		floorAt("Pad", t.position, V(0.08, 0.2, 0.08), Enum.Material.Metal)
	end)
	for _, delay in { 2, 8, 24 } do
		PH.at(t.switch + delay, function()
			local p = t.r.Position - t.c
			PH.note(t.name, string.format("%d %s %s %.6g %.6g %.6g", delay, t.h.FloorMaterial.Name,
				t.h:GetState().Name, p.X, p.Y, p.Z))
		end)
	end
end

local steps = {}
for j, height in { 1.99, 2, 2.005, 2.01, 2.02, 2.04, 2.06, 2.08, 2.1, 2.125, 2.15, 2.175, 2.2, 2.225, 2.24, 2.25 } do
	local c = V(0, 32, j * 12)
	floorAt("Start", c - V(15, 0.5, 0), V(30, 1, 10))
	floorAt("Step", c + V(40, height / 2, 0), V(80, height, 10), Enum.Material.Metal)
	local h, r = makeRig("Walker", c + V(-6, 3, 0), false, { AutomaticScalingEnabled = false })
	table.insert(steps, { h = h, r = r, height = height, crossed = false, maxX = -6, maxY = 3 })
	if j % 2 == 0 then rs.Heartbeat:Wait() end
end
for _ = 1, 12 do rs.Heartbeat:Wait() end
PH.at(4, function()
	for _, t in steps do t.h:Move(Vector3.xAxis) end
end)
for frame = 5, 72 do
	PH.at(frame, function()
		for _, t in steps do
			local p = t.r.Position
			t.maxX = math.max(t.maxX, p.X)
			t.maxY = math.max(t.maxY, p.Y - 32)
			if p.X > 3 and t.h.FloorMaterial == Enum.Material.Metal then t.crossed = true end
		end
	end)
end
PH.at(73, function()
	for _, t in steps do
		t.h:Move(Vector3.zero)
		PH.note("step-" .. t.height, string.format("%s %.7g %.7g", tostring(t.crossed), t.maxX, t.maxY))
	end
end)
PH.watch(rs.PostSimulation, "dt")
PH.run(75)
