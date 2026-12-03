-- physics: frames=72 context=server tags=hinge,linkage
-- A diagonal tension member catches a driven four-bar as its end-to-end distance grows.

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

local frame = block("Base", 0, 16, 0, V(6, 0.4, 0.4), true)
local coupler = block("Coupler", 0, 20, 0, V(6, 0.4, 0.4))
coupler.CanCollide = false
local function pin(first, second, offset0, offset1)
	local hinge = joint("HingeConstraint", first, second, offset0, offset1)
	hinge.Attachment0.Orientation = V(0, 90, 0)
	hinge.Attachment1.Orientation = V(0, 90, 0)
	return hinge
end
for _, x in { -3, 3 } do
	local arm = block("Arm" .. x, x, 18, 0, V(0.4, 4, 0.4))
	arm.CanCollide = false
	local driver = pin(frame, arm, V(x, 0, 0), V(0, -2, 0))
	pin(arm, coupler, V(0, 2, 0), V(x, 0, 0))
	if x < 0 then
		driver.ActuatorType = Enum.ActuatorType.Motor
		driver.AngularVelocity = 2
		driver.MotorMaxTorque = 3000
		PH.trace(arm)
	end
end
local brace = joint("RopeConstraint", frame, coupler, V(-3, 0, 0), V(3, 0, 0))
brace.Length = 7.6
PH.trace(coupler)
PH.run()
