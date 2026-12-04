-- physics: frames=150 context=server tags=hinge,servo,softlock,constraint-props
-- Two vertical-axis hinge servos reach 45 degrees, one with SoftlockServoUponReachingTarget; both arms then take the same angular impulse.
local V = Vector3.new

local function attach(part, cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = part
	return a
end

local up = CFrame.Angles(0, 0, math.pi / 2)
for i, softlock in { false, true } do
	local z = -6 + 12 * (i - 1)
	local post = PH.part({ Name = "Post" .. i, Size = V(1, 1, 1), Position = V(0, 10, z), Anchored = true, CanCollide = false })
	local arm = PH.part({ Name = if softlock then "Softlock" else "Plain", Size = V(4, 0.5, 0.5), Position = V(2, 10, z), CanCollide = false })
	local hinge = Instance.new("HingeConstraint")
	hinge.Attachment0 = attach(post, up)
	hinge.Attachment1 = attach(arm, CFrame.new(-2, 0, 0) * up)
	hinge.ActuatorType = Enum.ActuatorType.Servo
	hinge.ServoMaxTorque = 50
	hinge.AngularSpeed = 4
	hinge.SoftlockServoUponReachingTarget = softlock
	hinge.TargetAngle = 45
	hinge.Parent = post
	PH.trace(arm)
	PH.at(90, function() arm:ApplyAngularImpulse(V(0, 3 * arm.AssemblyMass, 0)) end)
end

PH.run()
