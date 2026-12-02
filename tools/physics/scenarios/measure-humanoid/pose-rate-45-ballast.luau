-- physics: frames=64 context=server tags=humanoid,standing,forces studio-version=0.747
local rootDensity, legDensity, otherDensity = 6.8125, 1.9375, 1
local V = Vector3.new
local initialGravity = workspace.Gravity
workspace.Gravity = 196.2
PH.part({ Name = "Floor", Anchored = true, Position = V(0, -0.5, 0), Size = V(14, 1, 14),
	Material = Enum.Material.Concrete })
local model = Instance.new("Model")
model.Name = "R6"
local parts = {}
local function limb(name, size, offset, density, parent, joint)
	local part = PH.part({ Name = name, Size = size, CFrame = CFrame.new(V(0, 3, 0) + offset),
		CanCollide = name == "Torso" or name == "Head", TopSurface = Enum.SurfaceType.Smooth,
		BottomSurface = Enum.SurfaceType.Smooth, CustomPhysicalProperties = PhysicalProperties.new(density, 0.3, 0.5, 1, 1) }, model)
	table.insert(parts, part)
	if parent then
		local motor = Instance.new("Motor6D")
		motor.Name, motor.Part0, motor.Part1 = joint, parent, part
		motor.C0 = parent.CFrame:ToObjectSpace(part.CFrame)
		motor.Parent = parent
	end
	return part
end
local root = limb("HumanoidRootPart", V(2, 2, 1), Vector3.zero, rootDensity)
root.RootPriority = 127
local torso = limb("Torso", V(2, 2, 1), Vector3.zero, otherDensity, root, "RootJoint")
limb("Head", V(2, 1, 1), V(0, 1.5, 0), otherDensity, torso, "Neck")
for index, side in { "Left", "Right" } do
	local sign = 2 * index - 3
	limb(side .. " Arm", V(1, 2, 1), V(sign * 1.5, 0, 0), otherDensity, torso, side .. " Shoulder")
	limb(side .. " Leg", V(1, 2, 1), V(sign * 0.5, -2, 0), legDensity, torso, side .. " Hip")
end
local humanoid = Instance.new("Humanoid")
humanoid.RigType = Enum.HumanoidRigType.R6
humanoid.AutomaticScalingEnabled = false
humanoid.HipHeight = 0
humanoid.Parent = model
model.PrimaryPart = root
model.Parent = workspace
root:SetNetworkOwner(nil)
PH.trace(root, "root")
PH.traceHumanoid(humanoid, "humanoid")
PH.at(1, function()
	for index, part in parts do
		PH.note("member-" .. index, string.format("%s %.17g %.17g", part.Name,
			part.CurrentPhysicalProperties.Density, part:GetMass()))
	end
end)

local function setPose(y, vy)
	model:PivotTo(CFrame.new(0, y, 0))
	root.AssemblyAngularVelocity = Vector3.zero
	root.AssemblyLinearVelocity = V(0, vy, 0)
end
local function write(y, vy)
	setPose(y, vy)
	local p, v, w = root.Position, root.AssemblyLinearVelocity, root.AssemblyAngularVelocity
	local c = root.CFrame:PointToObjectSpace(root.AssemblyCenterOfMass)
	PH.note("input", string.format("%.17g %.17g %.17g %.17g %.17g %.17g %.17g %.17g %.17g %.17g %.17g %.17g %.17g %.17g %s %s",
		workspace.Gravity, root.AssemblyMass, p.X, p.Y, p.Z, v.X, v.Y, v.Z, w.X, w.Y, w.Z,
		c.X, c.Y, c.Z, humanoid:GetState().Name, humanoid.FloorMaterial.Name))
end
for index, gravity in { 0, 24 } do
	local start = 8 + (index - 1) * 28
	PH.at(start, function()
		workspace.Gravity = gravity
		setPose(3, 0)
	end)
	PH.at(start + 16, function() write(3.125, 2.8846158981323242) end)
	PH.at(start + 20, function() setPose(3, 0) end)
	PH.at(start + 24, function() write(3.5, 2) end)
end
PH.watch(game:GetService("RunService").PostSimulation, "dt")
PH.run()
workspace.Gravity = initialGravity
