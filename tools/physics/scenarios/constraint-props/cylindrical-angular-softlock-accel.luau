-- physics: frames=150 context=server tags=cylindrical,servo,softlock,motor,acceleration,constraint-props
-- Two vertical-axis cylindrical joints: an angular servo with SoftlockAngularServoUponReachingTarget (knocked at PH90) and an angular motor with MotorMaxAngularAcceleration 2.
local V = Vector3.new

local function attach(part, cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = part
	return a
end

local up = CFrame.Angles(0, 0, math.pi / 2)
local arms = {}
for i, kind in { "Softlock", "Accelerating" } do
	local z = -6 + 12 * (i - 1)
	local column = PH.part({ Name = "Column" .. i, Size = V(1, 1, 1), Position = V(0, 10, z), Anchored = true, CanCollide = false })
	local arm = PH.part({ Name = kind, Size = V(4, 0.5, 0.5), Position = V(2, 10, z), CanCollide = false })
	local joint = Instance.new("CylindricalConstraint")
	joint.Attachment0 = attach(column, up)
	joint.Attachment1 = attach(arm, CFrame.new(-2, 0, 0) * up)
	joint.LimitsEnabled = true
	joint.LowerLimit = 0
	joint.UpperLimit = 0
	if kind == "Softlock" then
		joint.AngularActuatorType = Enum.ActuatorType.Servo
		joint.ServoMaxTorque = 50
		joint.AngularSpeed = 4
		joint.TargetAngle = 45
		joint.SoftlockAngularServoUponReachingTarget = true
	else
		joint.AngularActuatorType = Enum.ActuatorType.Motor
		joint.MotorMaxTorque = 100000
		joint.MotorMaxAngularAcceleration = 2
		joint.AngularVelocity = 5
	end
	joint.Parent = column
	arms[kind] = arm
	PH.trace(arm)
end
PH.at(90, function() arms.Softlock:ApplyAngularImpulse(V(0, 3 * arms.Softlock.AssemblyMass, 0)) end)

PH.run()
