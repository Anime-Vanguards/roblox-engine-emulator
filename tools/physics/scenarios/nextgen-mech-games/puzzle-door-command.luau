-- physics: frames=95 context=server tags=gate,prismatic,control
-- The pressure-door carriage receives one scripted open command with the plate and parcel removed.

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

local track = block("Track", 5, 2, 5, Vector3.one, true)
track.CanCollide = false
local door = block("Door", 5, 2, 5, V(0.6, 4, 4))
local slide = joint("PrismaticConstraint", track, door, Vector3.zero, Vector3.zero)
slide.Attachment0.Orientation = V(0, 0, 90)
slide.Attachment1.Orientation = V(0, 0, 90)
slide.ActuatorType = Enum.ActuatorType.Servo
slide.Speed = 12
slide.ServoMaxForce = 100000
PH.at(35, function() slide.TargetPosition = 5 end)
PH.trace(door)
PH.run()
