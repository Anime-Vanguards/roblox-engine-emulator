-- physics: frames=106 context=server tags=humanoid,rotation,contact studio-version=0.747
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
local function vector(v)
	return string.format("%.9g %.9g %.9g", v.X, v.Y, v.Z)
end
local function properties(p)
	local m = p.CurrentPhysicalProperties
	return string.format("%s %.9g %.9g %.9g %.9g", p.Material.Name, m.Density, m.Friction, m.FrictionWeight, p:GetMass())
end

for _, fifteen in { false, true } do
	for _, mode in { "floor", "air", "passive", "wall", "smooth-wall" } do
		for _, axis in { Vector3.xAxis, Vector3.zAxis } do
			local name = (if fifteen then "r15" else "r6") .. "-" .. mode .. (if axis.X == 1 then "-pitch" else "-roll")
			local c = V((#lanes % 5) * 32, 32, math.floor(#lanes / 5) * 32)
			local free = mode == "air" or mode == "passive"
			local wall = nil
			local floor = nil
			if not free then floor = floorAt("Floor", c - V(0, 0.5, 0), V(25, 1, 25)) end
			if mode == "wall" or mode == "smooth-wall" then
				wall = floorAt("Wall", c + V(0, 5, -3.5), V(16, 10, 1))
				if mode == "smooth-wall" then wall.CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 100, 1) end
			end
			local home = c + V(0, if free then 48 else 3, 0)
			local h, root, model = makeRig(name, home, fifteen, {
				HipHeight = if fifteen then 2 else 0, AutomaticScalingEnabled = false, AutoRotate = false,
				EvaluateStateMachine = mode ~= "passive",
			})
			PH.trace(root, name)
			PH.traceHumanoid(h, name .. "-h")
			PH.watch(h.StateChanged, name .. "-state")
			local torso = if fifteen then model.LowerTorso else model.Torso
			PH.note(name .. "-body", string.format("%.9g / %s / %s / %s", root.AssemblyMass, properties(torso),
				if floor then properties(floor) else "none", if wall then properties(wall) else "none"))
			table.insert(lanes, { name = name, h = h, root = root, model = model, home = home, axis = axis,
				free = free, passive = mode == "passive", wall = wall })
			if #lanes % 2 == 0 then rs.Heartbeat:Wait() end
		end
	end
end

local function setPose(t, degrees, spin)
	local model, root = t.model, t.root
	local cf = CFrame.new(t.home) * CFrame.fromAxisAngle(t.axis, math.rad(degrees))
	model:PivotTo(cf * root.CFrame:Inverse() * model:GetPivot())
	if t.wall then
		local minZ = math.huge
		for _, p in model:GetChildren() do
			if p:IsA("BasePart") and p.CanCollide then
				local c, s = p.CFrame, p.Size
				local extent = (math.abs(c.RightVector.Z) * s.X + math.abs(c.UpVector.Z) * s.Y + math.abs(c.LookVector.Z) * s.Z) * 0.5
				minZ = math.min(minZ, p.Position.Z - extent)
			end
		end
		if minZ < math.huge then
			local front = t.wall.Position.Z + t.wall.Size.Z * 0.5
			model:PivotTo(model:GetPivot() + V(0, 0, front - minZ))
		end
	end
	root.AssemblyLinearVelocity = if t.free then V(0, -8, 0) else Vector3.zero
	root.AssemblyAngularVelocity = t.axis * spin
end

PH.at(2, function()
	for _, t in lanes do if t.wall then t.h:Move(-Vector3.zAxis) end end
end)
local trials = {
	{ "still", 0, 0 }, { "small-plus", 1, 0 }, { "small-minus", -1, 0 },
	{ "medium-plus", 8, 0 }, { "medium-minus", -8, 0 }, { "spin-small", 0, 1.5 },
	{ "spin-medium", 0, -8 }, { "combined-plus", 8, 4 }, { "combined-minus", 8, -4 },
	{ "inertia", 0, 0 }, { "large", 28, 0 }, { "largest", 55, 0 }, { "spin-large", 0, 32 },
}
for index, trial in trials do
	local first = 17 + (index - 1) * 7
	PH.at(first - 3, function()
		for _, t in lanes do
			setPose(t, 0, 0)
			if not t.passive then
				local state = if t.free then Enum.HumanoidStateType.Freefall else Enum.HumanoidStateType.Running
				if t.h:GetState() ~= state then t.h:ChangeState(state) end
			end
		end
	end)
	PH.at(first, function()
		for _, t in lanes do
			setPose(t, trial[2], trial[3])
			if trial[1] == "inertia" then t.root:ApplyAngularImpulse(t.axis * t.root.AssemblyMass) end
			PH.note(t.name .. "-" .. trial[1], vector(t.root.CFrame.UpVector) .. " / "
				.. vector(t.root.AssemblyAngularVelocity) .. " / " .. vector(t.root.AssemblyLinearVelocity)
				.. " / " .. t.h:GetState().Name .. " " .. t.h.FloorMaterial.Name)
		end
	end)
end
PH.watch(rs.PostSimulation, "dt")
PH.run(106)
