-- physics: frames=110 context=server tags=prismatic,platform,parcel
-- A guided fork stops short while a side impulse sends its crate across a gap onto a shelf.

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

local guide = block("Guide", 0, 8, 0, Vector3.one, true)
guide.CanCollide = false
local fork = block("Fork", 0, 8, 0, V(6, 0.6, 4))
local slide = joint("PrismaticConstraint", guide, fork, Vector3.zero, Vector3.zero)
slide.Attachment0.Orientation = V(0, 0, 90)
slide.Attachment1.Orientation = V(0, 0, 90)
slide.ActuatorType = Enum.ActuatorType.Motor
slide.MotorMaxForce = 100000
slide.Velocity = 0
local crate = block("Crate", 0, 9.5, 0, Vector3.one * 2)
block("Shelf", 8, 11.6, 0, V(8, 0.6, 5), true)
PH.trace(crate)
PH.trace(fork)
PH.at(10, function() slide.Velocity = 8 end)
PH.at(40, function() slide.Velocity = 0 end)
PH.at(46, function() crate:ApplyImpulse(V(28, 4, 0) * crate.AssemblyMass) end)
PH.at(110, function() PH.note("reached-shelf", crate.Position.X > 4 and crate.Position.Y > 11) end)
PH.run()
