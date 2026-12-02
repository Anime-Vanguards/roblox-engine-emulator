-- physics: frames=116 context=server tags=humanoid,walking,wall,friction,autorotate studio-version=0.747
local V = Vector3.new

local function makeRig(name, position)
	local m = Instance.new("Model")
	m.Name = name
	local function limb(label, size, offset, parent, joint)
		local part = PH.part({ Name = label, Size = size, Position = position + offset,
			CanCollide = label == "Torso" or label == "Head",
			TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }, m)
		if parent then
			local motor = Instance.new("Motor6D")
			motor.Name, motor.Part0, motor.Part1 = joint, parent, part
			motor.C0 = parent.CFrame:ToObjectSpace(part.CFrame)
			motor.Parent = parent
		end
		return part
	end
	local root = limb("HumanoidRootPart", V(2, 2, 1), Vector3.zero)
	root.RootPriority = 127
	local torso = limb("Torso", V(2, 2, 1), Vector3.zero, root, "RootJoint")
	limb("Head", V(2, 1, 1), V(0, 1.5, 0), torso, "Neck")
	for _, sign in { -1, 1 } do
		local side = if sign < 0 then "Left" else "Right"
		limb(side .. " Arm", V(1, 2, 1), V(sign * 1.5, 0, 0), torso, side .. " Shoulder")
		limb(side .. " Leg", V(1, 2, 1), V(sign * 0.5, -2, 0), torso, side .. " Hip")
	end
	m.PrimaryPart = root
	local h = Instance.new("Humanoid")
	h.RigType = Enum.HumanoidRigType.R6
	h.Parent = m
	m.Parent = workspace
	if game:GetService("RunService"):IsServer() then root:SetNetworkOwner(nil) end
	return h, root, m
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

local rs = game:GetService("RunService")
local lanes = {}
local function material(p)
	local x = p.CurrentPhysicalProperties
	return string.format("%s %.9g %.9g %.9g %.9g %.9g %.9g", p.Material.Name, x.Density, x.Friction,
		x.FrictionWeight, x.Elasticity, x.ElasticityWeight, p:GetMass())
end
local function pose(t)
	local cf, v, w = t.root.CFrame, t.root.AssemblyLinearVelocity, t.root.AssemblyAngularVelocity
	local maxX, leading = -math.huge, ""
	for _, p in t.parts do
		if p.CanCollide then
			local c, s = p.CFrame, p.Size
			local x = p.Position.X + (math.abs(c.RightVector.X) * s.X + math.abs(c.UpVector.X) * s.Y
				+ math.abs(c.LookVector.X) * s.Z) * 0.5
			if x > maxX then maxX, leading = x, p.Name end
		end
	end
	return string.format("%.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g %s %s %s",
		t.faceX - maxX, v.X, v.Y, v.Z, math.atan2(-cf.LookVector.X, -cf.LookVector.Z),
		w.X, w.Y, w.Z, cf.UpVector.X, cf.UpVector.Y, cf.UpVector.Z, t.root.AssemblyMass, leading, t.h:GetState().Name, t.h.FloorMaterial.Name)
end
for _, kind in { "dry", "smooth", "free" } do
	for _, rotate in { true, false } do
		local c = V(0, 32, (17 + #lanes) * 40)
		local name = kind .. (if rotate then "-rotate" else "-fixed")
		local floor = floorAt("Floor", c - V(0, 0.5, 0), V(110, 1, 38), Enum.Material.Concrete)
		local h, root, model = makeRig(name, c + V(0, 3, 0))
		h.AutoRotate = rotate
		local wall = nil
		if kind ~= "free" then
			wall = floorAt("Wall", c + V(5, 4, 0), V(1, 8, 36))
			if kind == "smooth" then
				local p = wall.CurrentPhysicalProperties
				wall.CustomPhysicalProperties = PhysicalProperties.new(p.Density, 0, p.Elasticity, 100, p.ElasticityWeight)
			end
		end
		local t = { name = name, h = h, root = root, faceX = c.X + 4.5, parts = {} }
		for _, p in model:GetChildren() do if p:IsA("BasePart") then table.insert(t.parts, p) end end
		table.sort(t.parts, function(a, b) return a.Name < b.Name end)
		if wall then
			PH.watch(wall.Touched, name .. "-touch", function(part)
				return part.Name .. " / " .. tostring(part:IsDescendantOf(model)) .. " " .. tostring(part.CanCollide) .. " / " .. pose(t)
			end)
		end
		PH.note(name .. "-properties", string.format("%.9g / %s / %s / %s", root.AssemblyMass, material(model.Torso),
			material(floor), if wall then material(wall) else "none"))
		watch(h, root, name)
		table.insert(lanes, t)
		rs.Heartbeat:Wait()
	end
end
for _ = 1, 8 do rs.Heartbeat:Wait() end
PH.at(35, function() for _, t in lanes do t.h:Move(V(1, 0, -0.5)) end end)
PH.watch(rs.PostSimulation, "dt", function(dt)
	if PH.frame() >= 32 then
		for _, t in lanes do PH.note(t.name .. "-contact", pose(t)) end
	end
	return dt
end)
PH.run(116)
