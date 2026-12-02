-- physics: frames=159 context=server tags=humanoid,walk,mass,gravity,friction studio-version=0.747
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

local gravity = workspace.Gravity
local rigs = {}
local lane = 0
for _, surface in { "Ice", "Low", "High" } do
	for _, body in { "normal", "light", "heavy", "massless" } do
		lane += 1
		local c = V(0, 32, lane * 12)
		local floor = floorAt("Floor", c - V(0, 0.5, 0), V(420, 1, 10),
			if surface == "Ice" then Enum.Material.Ice else Enum.Material.Concrete)
		if surface ~= "Ice" then
			floor.CustomPhysicalProperties = PhysicalProperties.new(1, if surface == "Low" then 0.08 else 0.4, 0, 100, 1)
		end
		local label = surface .. "-" .. body
		local h, r, model = makeRig(label, c + V(0, 3, 0), false, { WalkSpeed = 160 })
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") then
				local q = part.CurrentPhysicalProperties
				local scale = if body == "light" then 0.5 elseif body == "heavy" then 2 else 1
				part.CustomPhysicalProperties = PhysicalProperties.new(q.Density * scale, q.Friction,
					q.Elasticity, q.FrictionWeight, q.ElasticityWeight)
				if body == "massless" and (part.Name:find(" Arm") or part.Name:find(" Leg")) then part.Massless = true end
			end
		end
		local fp, bp = floor.CurrentPhysicalProperties, model.Torso.CurrentPhysicalProperties
		PH.note(label .. "-properties", string.format("%.9g %.9g %.9g %.9g %.9g", fp.Friction, fp.FrictionWeight,
			bp.Friction, bp.FrictionWeight, r.AssemblyMass))
		PH.trace(r, label)
		table.insert(rigs, { h = h, r = r, m = model, origin = model:GetPivot(), label = label })
	end
end
for j, g in { 98.1, 196.2, 392.4 } do
	local first = 2 + (j - 1) * 52
	PH.at(first, function()
		workspace.Gravity = g
		for _, t in rigs do
			t.h:Move(Vector3.zero)
			t.m:PivotTo(t.origin)
			t.r.AssemblyLinearVelocity = Vector3.zero
			t.r.AssemblyAngularVelocity = Vector3.zero
		end
	end)
	PH.at(first + 16, function()
		for _, t in rigs do
			PH.note(t.label .. "-start", string.format("%.9g %.9g %s", workspace.Gravity, t.r.AssemblyMass, t.h.FloorMaterial.Name))
			t.h:Move(Vector3.xAxis)
		end
	end)
	PH.at(first + 31, function() for _, t in rigs do t.h:Move(Vector3.zero) end end)
end
local rs = game:GetService("RunService")
for _ = 1, 3 do rs.Heartbeat:Wait() end
PH.watch(rs.PostSimulation, "dt")
PH.run(159)
workspace.Gravity = gravity
