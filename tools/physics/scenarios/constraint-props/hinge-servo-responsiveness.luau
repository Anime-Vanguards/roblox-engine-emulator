-- physics: frames=150 context=server tags=hinge,servo,responsiveness,constraint-props
-- Two arms on vertical-axis hinge servos turn to 90 degrees, one with AngularResponsiveness 5 and one with 45.
local V = Vector3.new

local function attach(part, cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = part
	return a
end

local up = CFrame.Angles(0, 0, math.pi / 2)
for i, responsiveness in { 5, 45 } do
	local z = -6 + 12 * (i - 1)
	local post = PH.part({ Name = "Post" .. i, Size = V(1, 1, 1), Position = V(0, 10, z), Anchored = true, CanCollide = false })
	local arm = PH.part({ Name = "Arm" .. responsiveness, Size = V(4, 0.5, 0.5), Position = V(2, 10, z), CanCollide = false })
	local hinge = Instance.new("HingeConstraint")
	hinge.Attachment0 = attach(post, up)
	hinge.Attachment1 = attach(arm, CFrame.new(-2, 0, 0) * up)
	hinge.ActuatorType = Enum.ActuatorType.Servo
	hinge.ServoMaxTorque = 100000
	hinge.AngularSpeed = 10
	hinge.AngularResponsiveness = responsiveness
	hinge.TargetAngle = 0
	hinge.Parent = post
	PH.trace(arm)
	PH.at(20, function() hinge.TargetAngle = 90 end)
	PH.at(149, function() PH.note("angle-" .. responsiveness, hinge.CurrentAngle) end)
end

PH.run()
