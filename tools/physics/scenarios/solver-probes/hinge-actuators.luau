-- physics: frames=60 context=server tags=constraints,hinge,motor,servo,solver-probe studio-version=0.747
-- Hinged 4-stud planks in zero gravity: a strong motor at 3 rad/s, a motor limited to 20 torque, and a servo to 90 degrees
-- at 2 rad/s. Nextgen holds the strong motor at exactly 3 rad/s and settles the servo on its target.
workspace.Gravity = 0
local function hinge(z, label, setup)
	local base = PH.part({ Anchored = true, CanCollide = false, Size = Vector3.one, Position = Vector3.new(0, 1, z) })
	local plank = PH.part({ CanCollide = false, Size = Vector3.new(4, 1, 1), Position = Vector3.new(2.5, 1, z) })
	local a0 = Instance.new("Attachment")
	a0.Position, a0.Axis, a0.SecondaryAxis = Vector3.new(0.5, 0, 0), Vector3.new(0, 0, 1), Vector3.new(1, 0, 0)
	a0.Parent = base
	local a1 = Instance.new("Attachment")
	a1.Position, a1.Axis, a1.SecondaryAxis = Vector3.new(-2, 0, 0), Vector3.new(0, 0, 1), Vector3.new(1, 0, 0)
	a1.Parent = plank
	local h = Instance.new("HingeConstraint")
	h.Attachment0, h.Attachment1 = a0, a1
	setup(h)
	h.Parent = plank
	PH.trace(plank, label)
end
hinge(-10, "motor", function(h) h.ActuatorType, h.AngularVelocity, h.MotorMaxTorque, h.MotorMaxAcceleration = Enum.ActuatorType.Motor, 3, 1e6, math.huge end)
hinge(0, "motor-weak", function(h) h.ActuatorType, h.AngularVelocity, h.MotorMaxTorque, h.MotorMaxAcceleration = Enum.ActuatorType.Motor, 3, 20, math.huge end)
hinge(10, "servo", function(h) h.ActuatorType, h.TargetAngle, h.AngularSpeed, h.ServoMaxTorque = Enum.ActuatorType.Servo, 90, 2, 1e6 end)
PH.run(60)
