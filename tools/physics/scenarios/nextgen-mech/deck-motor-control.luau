-- physics: frames=48 context=server tags=hinge,motor
-- A grounded motor swings a single vertical link with an offset center of mass.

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

local base = block("Base", -3, 16, 0, Vector3.one, true)
base.CanCollide = false
local arm = block("Arm", -3, 18, 0, V(0.4, 4, 0.4))
local hinge = joint("HingeConstraint", base, arm, Vector3.zero, V(0, -2, 0))
hinge.Attachment0.Orientation = V(0, 90, 0)
hinge.Attachment1.Orientation = V(0, 90, 0)
hinge.ActuatorType = Enum.ActuatorType.Motor
hinge.AngularVelocity = 2
hinge.MotorMaxTorque = 3000
PH.trace(arm)
PH.run()
