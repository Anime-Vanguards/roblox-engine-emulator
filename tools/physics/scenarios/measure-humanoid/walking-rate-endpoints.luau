-- physics: frames=16 context=server tags=humanoid,walking,rotation,stepping studio-version=0.747
local V = Vector3.new
local gravity = workspace.Gravity
workspace.Gravity = 196.2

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

local turn = V(0.5, 0, -1).Unit
local unit = 2 ^ -19
local targets = { 16, 21 - unit, 21, 21 + unit, 24 }
local lanes = {}
local function series(label, direction, limit, fifteen, clearance, slick)
	for index, target in targets do
		local count = #lanes
		local center = V(16 * (count % 8), 0, 16 * math.floor(count / 8))
		local name = string.format("%s-%d", label, index)
		PH.part({ Name = "Floor", Anchored = true, Position = center - V(0, 0.5, 0),
			Size = V(14, 1, 14), Material = Enum.Material.Plastic,
			CustomPhysicalProperties = PhysicalProperties.new(0.1, if slick then 0 else 1.2, 1, 100, 0) })
		local h, root = makeRig(name, center + V(0, clearance + 0.1, 0), fifteen, {
			HipHeight = clearance - (if fifteen then 1 else 3), AutomaticScalingEnabled = false,
			WalkSpeed = limit or target })
		local move = if limit then direction * (target / limit) else direction
		table.insert(lanes, { name = name, h = h, root = root, move = move })
		PH.trace(root, name)
		PH.traceHumanoid(h, name .. "-h")
		PH.note(name .. "-input", string.format("%.17g %.17g %.17g %.17g %.17g %.17g %.17g",
			target, h.WalkSpeed, move.X, move.Z, move.Magnitude, clearance, root.AssemblyMass))
	end
end

series("r6-turn", turn, nil, false, 3, false)
series("r6-unscaled-vector", V(0.5, 0, -1), nil, false, 3, false)
series("r6-straight", -Vector3.zAxis, nil, false, 3, false)
series("r6-quarter-turn", Vector3.xAxis, nil, false, 3, false)
series("r6-diagonal", V(-1, 0, -1).Unit, nil, false, 3, false)
series("r6-analog-turn", turn, 32, false, 3, false)
series("r6-analog-straight", -Vector3.zAxis, 32, false, 3, false)
series("r6-raised", turn, nil, false, 5, false)
series("r15-turn", turn, nil, true, 3, false)
series("r15-raised", turn, nil, true, 5, false)
series("r6-slick", turn, nil, false, 3, true)
PH.at(2, function()
	for _, t in lanes do
		t.h:Move(t.move, false)
		PH.note(t.name .. "-accepted", string.format("%.17g %.17g %.17g %.17g",
			t.h.WalkSpeed, t.h.MoveDirection.X, t.h.MoveDirection.Z, t.root.AssemblyAngularVelocity.Y))
	end
end)
PH.watch(game:GetService("RunService").PostSimulation, "dt")
PH.run()
workspace.Gravity = gravity

