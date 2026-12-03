-- physics: frames=90 context=server tags=prismatic,rope,load
-- A vertical motor lifts a 1000:1 suspended load and releases the load while the motor continues upward.

local V = Vector3.new

local function block(name, x, y, z, size, anchored)
	return PH.part({
		Name = name, Position = V(x, y, z), Size = size,
		Anchored = anchored or false,
	})
end

local function joint(kind, first, second, offset0, offset1)
	local a = Instance.new("Attachment", first)
	local b = Instance.new("Attachment", second)
	a.Position = offset0
	b.Position = offset1
	local constraint = Instance.new(kind)
	constraint.Attachment0 = a
	constraint.Attachment1 = b
	constraint.Parent = first
	return constraint
end

local mast = block("Mast", 0, 24, 0, Vector3.one, true)
mast.CanCollide = false
local carriage = block("Carriage", 0, 24, 0, Vector3.one)
carriage.CustomPhysicalProperties = PhysicalProperties.new(0.1, 0, 0)
local load = block("Load", 0, 20, 0, Vector3.one)
load.CustomPhysicalProperties = PhysicalProperties.new(100, 0, 0)
local slide = joint("PrismaticConstraint", mast, carriage, Vector3.zero, Vector3.zero)
slide.Attachment0.CFrame = CFrame.Angles(0, 0, math.pi / 2)
slide.Attachment1.CFrame = slide.Attachment0.CFrame
slide.ActuatorType = Enum.ActuatorType.Motor
slide.MotorMaxForce = 50000
slide.Velocity = 0
local tether = joint("RopeConstraint", carriage, load, Vector3.zero, Vector3.zero)
tether.Length = 4
PH.trace(carriage)
PH.trace(load)
PH.at(10, function() slide.Velocity = 7 end)
PH.at(40, function() tether.Enabled = false end)
PH.run()
