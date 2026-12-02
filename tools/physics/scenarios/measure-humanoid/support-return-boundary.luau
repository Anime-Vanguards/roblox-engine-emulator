-- physics: frames=114 context=server tags=humanoid,standing,forces,gravity studio-version=0.747
local V = Vector3.new
local initialGravity = workspace.Gravity
workspace.Gravity = 0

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

local lanes = {}
local word = buffer.create(4)
local offsets = { -4, -2, -1, 0, 1, 2, 4 }
local function series(label, fifteen, clearance, excess)
	local capped = math.min(excess, 0.1 * clearance)
	local predictedSpeed = 3000 * capped / 130
	buffer.writef32(word, 0, predictedSpeed)
	local bits = buffer.readu32(word, 0)
	local speeds = { 22.99 * capped, 23.15 * capped }
	for _, offset in offsets do
		buffer.writeu32(word, 0, bits + offset)
		table.insert(speeds, buffer.readf32(word, 0))
	end
	for index, speed in speeds do
		local count = #lanes
		local center = V(16 * (count % 9), 0, 16 * math.floor(count / 9))
		local name = string.format("%s-%d", label, index)
		PH.part({ Name = "Floor", Anchored = true, Size = V(12, 1, 12),
			Position = center - V(0, 0.5, 0), Material = Enum.Material.Concrete })
		local h, root, model = makeRig(name, center + V(0, clearance, 0), fifteen, {
			HipHeight = clearance - (if fifteen then 1 else 3), AutomaticScalingEnabled = false })
		table.insert(lanes, { name = name, h = h, root = root, model = model,
			center = center, clearance = clearance, excess = excess, speed = speed })
		PH.trace(root, name)
		PH.traceHumanoid(h, name .. "-h")
	end
end

series("r6-short-near", false, 3, 0.125)
series("r6-short-far", false, 3, 0.5)
series("r6-medium-near", false, 5, 0.25)
series("r6-medium-far", false, 5, 1)
series("r6-tall-far", false, 7.5, 1.25)
series("r15-short-near", true, 3, 0.125)
series("r15-short-far", true, 3, 0.5)
series("r15-medium-far", true, 5, 1)
local function setPose(t, excess, velocity)
	t.model:PivotTo(CFrame.new(t.center + V(0, t.clearance + excess, 0)))
	t.root.AssemblyAngularVelocity = Vector3.zero
	t.root.AssemblyLinearVelocity = V(0, velocity, 0)
end

for index, gravity in { 0, 24, 196.2 } do
	local first = (index - 1) * 38
	PH.at(first, function()
		workspace.Gravity = gravity
		if first > 0 then
			for _, t in lanes do setPose(t, 0, 0) end
		end
	end)
	PH.at(first + 20, function()
		for _, t in lanes do
			setPose(t, t.excess, t.speed)
			PH.note(t.name .. "-input", string.format("%.17g %.17g %.17g %.17g %.17g %.17g %s %s",
				workspace.Gravity, t.clearance, t.excess, t.speed,
				t.root.Position.Y, t.root.AssemblyLinearVelocity.Y, t.h:GetState().Name, t.h.FloorMaterial.Name))
		end
	end)
end
PH.watch(game:GetService("RunService").PostSimulation, "dt")
PH.run()
workspace.Gravity = initialGravity

