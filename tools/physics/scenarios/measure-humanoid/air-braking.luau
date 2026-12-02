-- physics: frames=115 context=server tags=humanoid,walk,freefall,braking studio-version=0.747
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
local function trial(label, initial, target, walkSpeed, grounded)
	lane += 1
	local c = V(0, 32, lane * 14)
	floorAt("Floor", c - V(0, 0.5, 0), V(500, 1, 12), Enum.Material.Metal)
	local h, r, m = makeRig(label, c + V(0, if grounded then 3 else 520, 0), false, {
		WalkSpeed = walkSpeed, JumpPower = 50, UseJumpPower = true })
	watch(h, r, label)
	if grounded then
		PH.at(12, function() h:Move(Vector3.xAxis) end)
		PH.at(31, function() h.Jump = true end)
	else
		PH.at(25, function()
			m:PivotTo(CFrame.new(c + V(0, 600, 0)))
			r.AssemblyLinearVelocity = V(initial, -8, 0)
			r.AssemblyAngularVelocity = Vector3.zero
			if initial == walkSpeed then h:Move(Vector3.xAxis) end
		end)
		PH.at(36, function() r.AssemblyLinearVelocity = V(initial, r.AssemblyLinearVelocity.Y, 0) end)
	end
	PH.at(37, function() h:Move(target) end)
end
for _, v in { 0, 4, 8, 16, 32, 64 } do trial("stop-" .. v, v, Vector3.zero, 16, false) end
for _, w in { 8, 16, 32 } do
	trial("start-" .. w, 0, Vector3.xAxis, w, false)
	trial("reverse-" .. w, w, -Vector3.xAxis, w, false)
	trial("turn-" .. w, w, Vector3.zAxis, w, false)
end
trial("overspeed", 64, Vector3.xAxis, 16, false)
trial("jump-stop", 16, Vector3.zero, 16, true)
trial("jump-hold", 16, Vector3.xAxis, 16, true)
local rs = game:GetService("RunService")
for _ = 1, 3 do rs.Heartbeat:Wait() end
PH.watch(rs.PostSimulation, "dt")
PH.run(115)
