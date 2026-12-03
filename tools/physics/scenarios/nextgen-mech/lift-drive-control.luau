-- physics: frames=48 context=server tags=prismatic,motor
-- An unloaded vertical slider first holds position under gravity, then accelerates upward.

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

local guide = block("Guide", 0, 24, 0, Vector3.one, true)
guide.CanCollide = false
local carriage = block("Carriage", 0, 24, 0, Vector3.one)
local slide = joint("PrismaticConstraint", guide, carriage, Vector3.zero, Vector3.zero)
slide.Attachment0.Orientation = V(0, 0, 90)
slide.Attachment1.Orientation = V(0, 0, 90)
slide.ActuatorType = Enum.ActuatorType.Motor
slide.MotorMaxForce = 50000
slide.Velocity = 0
PH.trace(carriage)
PH.at(10, function() slide.Velocity = 7 end)
PH.run()
