-- physics: frames=135 context=server tags=obby,platform,prismatic,chaotic
-- A scripted rider jumps between a horizontal shuttle and a vertical lift.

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

local function floor()
	return block("Floor", 0, -0.5, 0, V(140, 1, 100), true)
end

floor()
local function platform(name, pos, vertical)
	local pin = block("Guide", pos.X, pos.Y, pos.Z, Vector3.one, true)
	pin.CanCollide = false
	local deck = block(name, pos.X, pos.Y, pos.Z, V(6, 0.7, 4))
	local slide = joint("PrismaticConstraint", pin, deck, Vector3.zero, Vector3.zero)
	if vertical then
		slide.Attachment0.Orientation = V(0, 0, 90)
		slide.Attachment1.Orientation = V(0, 0, 90)
	end
	slide.ActuatorType = Enum.ActuatorType.Servo
	slide.Speed = 8
	slide.ServoMaxForce = 80000
	PH.trace(deck)
	return slide
end
local shuttle = platform("Shuttle", V(-8, 4, 0), false)
local lift = platform("Lift", V(5, 4, 0), true)
local rider = block("Rider", -7, 5.4, 0, V(1.1, 2, 1.1))
PH.at(8, function() shuttle.TargetPosition = 6 end)
PH.at(60, function() rider.AssemblyLinearVelocity = V(21, 24, 0) end)
PH.at(91, function() lift.TargetPosition = 4 end)
PH.trace(rider)
PH.run()
