-- physics: frames=64 context=server tags=humanoid,walking,standing,forces studio-version=0.747
local V = Vector3.new
local initialGravity = workspace.Gravity
workspace.Gravity = 196.2

local count = 0
local function rig(label, height, density)
	local origin = V(16 * (count % 12), 0, 16 * math.floor(count / 12))
	count += 1
	PH.part({ Name = "Floor", Anchored = true, Position = origin - V(0, 0.5, 0),
		Size = V(14, 1, 14), Material = Enum.Material.Concrete })
	local model = Instance.new("Model")
	model.Name = label
	local function limb(name, size, offset, parent, joint)
		local part = PH.part({ Name = name, Size = size, CFrame = CFrame.new(origin + V(0, height, 0) + offset),
			CanCollide = name == "Torso" or name == "Head", TopSurface = Enum.SurfaceType.Smooth,
			BottomSurface = Enum.SurfaceType.Smooth, CustomPhysicalProperties = PhysicalProperties.new(density, 0.3, 0.5, 1, 1) }, model)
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
	for side, sign in { Left = -1, Right = 1 } do
		limb(side .. " Arm", V(1, 2, 1), V(sign*1.5, 0, 0), torso, side .. " Shoulder")
		limb(side .. " Leg", V(1, 2, 1), V(sign*0.5, -2, 0), torso, side .. " Hip")
	end
	model.PrimaryPart = root
	local human = Instance.new("Humanoid")
	human.RigType = Enum.HumanoidRigType.R6
	human.AutomaticScalingEnabled = false
	human.HipHeight = 0
	human.Parent = model
	model.Parent = workspace
	root:SetNetworkOwner(nil)
	PH.trace(root, label)
	PH.traceHumanoid(human, label .. "-h")
	return { name = label, model = model, h = human, root = root, origin = origin }
end

-- These fractional inputs separate two ways of multiplying the target direction,
-- Move magnitude and WalkSpeed near a length of 21 studs/s.
local directions = {
	{ 22, 0.4268856644630432, -0.8537713289260864 },
	{ 27, 0.3478327691555023, -0.6956655383110046 },
	{ 26, -0.5711246728897095, -0.5711246728897095 },
	{ 30, 0.42000001668930054, -0.5600000023841858 },
	{ 23, -0.339095801115036, -0.847739577293396 },
	{ 30, 0.5600000023841858, -0.42000001668930054 },
	{ 25, 0.20372992753982544, -0.8149197101593018 },
	{ 27, 0.1886388212442398, -0.7545552849769592 },
}
local moving = {}
for i, row in directions do
	local t = rig("walk-" .. i, 3.1, 0.7)
	t.h.WalkSpeed = row[1]
	t.move = V(row[2], 0, row[3])
	table.insert(moving, t)
end
PH.at(2, function()
	for _, t in moving do
		t.h:Move(t.move, false)
		local q = t.h.MoveDirection
		PH.note(t.name .. "-accepted", string.format("%.17g %.17g %.17g %.17g %.17g %.17g",
			t.h.WalkSpeed, t.move.X, t.move.Z, t.move.Magnitude, q.X, q.Z))
	end
end)
PH.at(7, function()
	for _, t in moving do t.h:Move(Vector3.zero, false) end
end)

local standing = {}
local word = buffer.create(4)
for i, density in { 0.175, 0.7, 1.05, 2.5, 4 } do
	for j, excess in { 0.125, 0.5 } do
		local speed = 3000 * math.min(excess, 0.3) / 130
		buffer.writef32(word, 0, speed)
		local center = buffer.readu32(word, 0)
		for k, offset in { -8, -2, 0, 1, 2, 3, 4, 5, 12 } do
			local t = rig(string.format("stand-%d-%d-%d", i, j, k), 3, density)
			buffer.writeu32(word, 0, center + offset)
			t.excess, t.speed = excess, buffer.readf32(word, 0)
			table.insert(standing, t)
		end
	end
end
local function setPose(t, excess, vy)
	t.model:PivotTo(CFrame.new(t.origin + V(0, 3 + excess, 0)))
	t.root.AssemblyAngularVelocity = Vector3.zero
	t.root.AssemblyLinearVelocity = V(0, vy, 0)
end
for i, g in { 0, 24 } do
	local first = 8 + (i - 1) * 28
	PH.at(first, function()
		workspace.Gravity = g
		for _, t in standing do setPose(t, 0, 0) end
	end)
	PH.at(first + 16, function()
		for _, t in standing do
			setPose(t, t.excess, t.speed)
			PH.note(t.name .. "-input", string.format("%.17g %.17g %.17g %.17g %.17g %s %s",
				workspace.Gravity, t.root.AssemblyMass, t.excess, t.root.Position.Y,
				t.root.AssemblyLinearVelocity.Y, t.h:GetState().Name, t.h.FloorMaterial.Name))
		end
	end)
end
PH.watch(game:GetService("RunService").PostSimulation, "dt")
PH.run()
workspace.Gravity = initialGravity
