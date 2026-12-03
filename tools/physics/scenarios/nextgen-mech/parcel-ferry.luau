-- physics: frames=120 context=server tags=game,prismatic,platform
-- A shuttle carries a loose parcel across a gap, brakes and reverses with the parcel still aboard.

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

local rail = block("Rail", -8, 10, 0, Vector3.one, true)
rail.CanCollide = false
local ferry = block("Ferry", -8, 10, 0, V(8, 0.5, 5))
local drive = joint("PrismaticConstraint", rail, ferry, Vector3.zero, Vector3.zero)
drive.ActuatorType = Enum.ActuatorType.Motor
drive.MotorMaxForce = 100000
drive.Velocity = 0
local parcel = block("Parcel", -8, 11.3, 0, Vector3.one * 2)
parcel.CustomPhysicalProperties = PhysicalProperties.new(1, 0.8, 0)
PH.trace(ferry)
PH.trace(parcel)
PH.at(15, function() drive.Velocity = 12 end)
PH.at(75, function() drive.Velocity = 0 end)
PH.at(90, function() drive.Velocity = -10 end)
PH.at(120, function() PH.note("aboard", math.abs(parcel.Position.X - ferry.Position.X) < 4 and parcel.Position.Y > 10) end)
PH.run()
