-- physics: frames=98 context=client tags=humanoid,rotation,climbing,contact studio-version=0.747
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
local diagonal = V(1, 0, 1).Unit
local mirror = V(1, 0, -1).Unit
local function vector(v)
	return string.format("%.9g %.9g %.9g", v.X, v.Y, v.Z)
end
local function moveRoot(t, cf)
	t.model:PivotTo(cf * t.root.CFrame:Inverse() * t.model:GetPivot())
end
local function pose(t)
	return vector(t.root.CFrame.UpVector) .. " / " .. vector(t.root.AssemblyAngularVelocity)
		.. " / " .. vector(t.root.AssemblyLinearVelocity) .. " / " .. t.h:GetState().Name .. " " .. t.h.FloorMaterial.Name
end
for _, fifteen in { false, true } do
	for _, kind in { "floor", "air", "floor-cube", "air-cube", "truss", "release" } do
		local c = V((#lanes % 6) * 32, 32, math.floor(#lanes / 6) * 32)
		local name = (if fifteen then "r15-" else "r6-") .. kind
		local air = string.find(kind, "air", 1, true) ~= nil
		local cube = string.find(kind, "cube", 1, true) ~= nil
		local truss = nil
		if not air then floorAt("Floor", c - V(0, 0.5, 0), V(25, 1, 25)) end
		if kind == "truss" or kind == "release" then
			truss = PH.part({ ClassName = "TrussPart", Name = "Truss", Anchored = true, Size = V(2, 60, 2), Position = c + V(0, 30, -5) })
		end
		local home = c + (if truss then V(0, 10, -3.49) elseif air then V(0, 50, 0) else V(0, 3, 0))
		local h, root, model = makeRig(name, home, fifteen, {
			HipHeight = if fifteen then 2 else 0, AutomaticScalingEnabled = false, AutoRotate = false,
		})
		if cube then
			root.Size = V(2, 2, 2)
			for _, p in model:GetChildren() do if p:IsA("BasePart") and p ~= root then p.Massless = true end end
		end
		PH.trace(root, name)
		PH.traceHumanoid(h, name .. "-h")
		PH.watch(h.StateChanged, name .. "-state")
		PH.note(name .. "-mass", root.AssemblyMass)
		table.insert(lanes, { name = name, h = h, root = root, model = model, home = home, air = air, truss = truss,
			trussAt = c + V(0, 30, -5), release = kind == "release" })
		rs.Heartbeat:Wait()
	end
end
for _ = 1, 5 do rs.Heartbeat:Wait() end
local trials = {
	{ "small-roll", Vector3.zAxis, 1, 0 }, { "small-pitch", Vector3.xAxis, 1, 0 },
	{ "roll-eight", Vector3.zAxis, 8, 0 }, { "diagonal-small", diagonal, 8, 0 },
	{ "diagonal-large", diagonal, 55, 0 }, { "mirror-large", mirror, 55, 0 },
	{ "diagonal-back", diagonal, -55, 0 }, { "diagonal-spin", diagonal, 0, 80 },
	{ "pure-large", Vector3.zAxis, 55, 0 }, { "pure-spin", Vector3.zAxis, 0, 80 },
}
for index, trial in trials do
	local first = 12 + (index - 1) * 9
	PH.at(first - 7, function()
		for _, t in lanes do
			if t.truss then t.truss.Position = t.trussAt end
			moveRoot(t, CFrame.new(t.home))
			t.root.AssemblyLinearVelocity = if t.air then V(0, -8, 0) else Vector3.zero
			t.root.AssemblyAngularVelocity = Vector3.zero
			t.h:Move(if t.truss then -Vector3.zAxis else Vector3.zero)
			if not t.truss then
				local target = if t.air then Enum.HumanoidStateType.Freefall else Enum.HumanoidStateType.Running
				if t.h:GetState() ~= target then t.h:ChangeState(target) end
			end
		end
	end)
	PH.at(first, function()
		for _, t in lanes do
			PH.note(t.name .. "-" .. trial[1] .. "-before", pose(t))
			local position = if t.truss then t.root.Position else t.home
			moveRoot(t, CFrame.new(position) * CFrame.fromAxisAngle(trial[2], math.rad(trial[3])))
			t.root.AssemblyLinearVelocity = if t.truss then V(0, 8, 0) elseif t.air then V(0, -8, 0) else Vector3.zero
			t.root.AssemblyAngularVelocity = trial[2] * trial[4]
			if t.release then t.truss.Position = t.trussAt + V(0, 0, -12) end
			PH.note(t.name .. "-" .. trial[1], pose(t))
		end
	end)
end
PH.watch(rs.PostSimulation, "dt")
PH.run(98)
