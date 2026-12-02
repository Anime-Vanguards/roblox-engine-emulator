-- physics: frames=69 context=server tags=humanoid,walk,friction,gravity studio-version=0.747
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
local rigs = {}
local originalGravity = workspace.Gravity
workspace.Gravity = 196.2
local function trial(label, material, mu, weight, bodyMu, bodyWeight, density)
	lane += 1
	local c = V(0, 32, lane * 12)
	local floor = floorAt("Floor", c - V(0, 0.5, 0), V(420, 1, 10), material)
	if mu ~= nil then floor.CustomPhysicalProperties = PhysicalProperties.new(1, mu, 0, weight, 1) end
	local h, r, model = makeRig(label, c + V(0, 3, 0), false, { WalkSpeed = 100 })
	if bodyMu ~= nil or density ~= nil then
		for _, p in model:GetChildren() do
			if p:IsA("BasePart") then
				local q = p.CurrentPhysicalProperties
				p.CustomPhysicalProperties = PhysicalProperties.new(density or q.Density, bodyMu or q.Friction,
					q.Elasticity, bodyWeight or q.FrictionWeight, q.ElasticityWeight)
			end
		end
	end
	local floorProps, bodyProps = floor.CurrentPhysicalProperties, model.Torso.CurrentPhysicalProperties
	PH.note(label .. "-properties", string.format("%.9g %.9g %.9g %.9g %.9g", floorProps.Friction, floorProps.FrictionWeight,
		bodyProps.Friction, bodyProps.FrictionWeight, r.AssemblyMass))
	PH.trace(r, label)
	table.insert(rigs, { h = h, r = r, m = model, origin = model:GetPivot() })
end
for _, mu in { 0, 0.02, 0.05, 0.1, 0.2, 0.4, 0.8, 1, 1.5, 2 } do
	trial("mu-" .. mu, Enum.Material.Concrete, mu, 100)
end
for _, weight in { 0, 1, 10, 50 } do
	for _, mu in { 0, 0.4 } do trial("weight-" .. weight .. "-" .. mu, Enum.Material.Concrete, mu, weight) end
end
for _, material in { Enum.Material.Concrete, Enum.Material.Plastic, Enum.Material.Grass, Enum.Material.Ice } do trial(material.Name, material) end
trial("low-body-friction", Enum.Material.Concrete, 0.4, 1, 0.05, 1)
trial("high-body-friction", Enum.Material.Concrete, 0.4, 1, 1, 1)
trial("heavy", Enum.Material.Concrete, 0.4, 100, nil, nil, 1.4)
trial("light", Enum.Material.Concrete, 0.4, 100, nil, nil, 0.35)
for j, start in { 6, 43 } do
	PH.at(start, function()
		PH.note("drive-" .. j, workspace.Gravity)
		for _, t in rigs do t.h:Move(Vector3.xAxis) end
	end)
	PH.at(start + 22, function() for _, t in rigs do t.h:Move(Vector3.zero) end end)
end
PH.at(31, function()
	workspace.Gravity = 98.1
	for _, t in rigs do
		t.m:PivotTo(t.origin)
		t.r.AssemblyLinearVelocity = Vector3.zero
		t.r.AssemblyAngularVelocity = Vector3.zero
	end
end)
local rs = game:GetService("RunService")
for _ = 1, 16 do rs.Heartbeat:Wait() end
PH.watch(rs.PostSimulation, "dt")
PH.run(69)
workspace.Gravity = originalGravity
