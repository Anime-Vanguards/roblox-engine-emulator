-- physics: frames=190 context=server tags=humanoid,freefall,contact,states studio-version=0.747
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

local state = Enum.HumanoidStateType
local rs = game:GetService("RunService")
local cases = {
	"r6-contact", "r6-no-rotate", "r6-yaw90", "r6-torso-deep", "r6-root-deep",
	"r6-torso-offset", "r6-outer-edge", "r6-detached-torso", "r6-physics",
	"r6-no-esm", "r6-toggle-esm", "r6-ordinary", "r15-contact",
	"r15-zero", "r15-zero-yaw90", "r15-zero-root4", "r15-zero-passive",
}

local function floorPart(name, top, size, material)
	return PH.part({ Name = name, Anchored = true, Position = top - V(0, 0.5, 0),
		Size = V(size.X, 1, size.Z), Material = material,
		TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth })
end

for index, label in cases do
	local c = V(((index - 1) % 4) * 112, 20, math.floor((index - 1) / 4) * 112)
	local edge = label == "r6-outer-edge"
	local floor = floorPart("Catch", c + V(if edge then 28 else 0, 0, 0),
		V(if edge then 50.4 else 100, 1, 100), Enum.Material.Brick)
	local fifteen = label:sub(1, 3) == "r15"
	local zero = label:find("zero", 1, true) ~= nil
	local deck = if zero then nil else floorPart("Deck", c + V(0, 12, 0), V(20, 1, 20), Enum.Material.Concrete)
	local h, root, model = makeRig(label, c + V(0, if zero then 7 else 15, 0), fifteen,
		{ AutomaticScalingEnabled = false, HipHeight = if fifteen and not zero then 2 else 0 })
	local torso = if fifteen then model.LowerTorso else model.Torso
	if label == "r6-no-rotate" then h.AutoRotate = false end
	if label:find("yaw90", 1, true) then model:PivotTo(model:GetPivot() * CFrame.Angles(0, math.rad(90), 0)) end
	if label == "r6-torso-deep" then torso.Size = V(1, 2, 2) end
	if label == "r6-root-deep" then root.Size = V(1, 2, 2) end
	if label == "r15-zero-root4" then root.Size = V(2, 4, 1) end
	if label == "r6-torso-offset" or edge then root.RootJoint.C0 = CFrame.new(3, 0, 0) end
	if label == "r15-zero-passive" then h.EvaluateStateMachine = false end

	PH.trace(root, label)
	PH.trace(torso, label .. "-torso")
	PH.traceHumanoid(h, label .. "-h")
	PH.watch(h.StateChanged, label .. "-state")
	local function witness()
		local onFloor = false
		for _, other in torso:GetTouchingParts() do
			if other == floor then onFloor = true end
		end
		PH.note(label .. "-contact", string.format("%s %s %s %s %s %.9g %.9g %.9g",
			tostring(onFloor), tostring(torso.CanCollide), tostring(root.CanCollide),
			tostring(h.AutoRotate), tostring(h.EvaluateStateMachine), h.Health, root.AssemblyMass, torso.AssemblyMass))
	end
	for _, frame in { 1, 35, 60, 75, 85, 95, 110, 125, 145, 165, 185 } do PH.at(frame, witness) end
	if deck then
		PH.at(36, function()
			if label ~= "r6-ordinary" then h:SetStateEnabled(state.Landed, false) end
			if label == "r6-no-esm" then h.EvaluateStateMachine = false end
			if label == "r6-physics" then h:ChangeState(state.Physics) end
		end)
		PH.at(40, function()
			if label == "r6-detached-torso" then root.RootJoint:Destroy() end
			deck:Destroy()
		end)
	end
	if label == "r6-toggle-esm" then
		PH.at(113, function() h.EvaluateStateMachine = false end)
		PH.at(150, function() h.EvaluateStateMachine = true end)
	end
end

for _ = 1, 3 do rs.Heartbeat:Wait() end
PH.watch(rs.PostSimulation, "dt")
PH.run(190)
