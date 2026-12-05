-- physics: frames=40 context=server tags=triage,hinge,servo
-- Studio: an empty 15-stud tray hinged at one end and tipped by a servo from f12 keeps its centre on the circle about the pivot from the first servo frame (at 1.5 rad/s, f12: x -7.00219, vx -0.131), at 1.5 and at 3 rad/s.
local V = Vector3.new
local function attachment(part, worldFrame)
	local a = Instance.new("Attachment")
	a.CFrame = part.CFrame:ToObjectSpace(worldFrame)
	a.Parent = part
	return a
end
local function lane(name, z, speed)
	local pin = PH.part({ Name = name .. "_bearing", Size = V(0.3, 0.3, 0.3), CFrame = CFrame.new(-14, 12, z), Anchored = true, CanCollide = false })
	local tray = PH.part({ Name = name .. "_tray", Size = V(15, 0.6, 12), CFrame = CFrame.new(-7, 12, z) })
	local frame = pin.CFrame * CFrame.Angles(0, -math.pi / 2, 0)
	local motor = Instance.new("HingeConstraint")
	motor.Attachment0, motor.Attachment1 = attachment(pin, frame), attachment(tray, frame)
	motor.ActuatorType, motor.AngularSpeed, motor.ServoMaxTorque = Enum.ActuatorType.Servo, speed, 4000000
	motor.Parent = pin
	PH.at(12, function() motor.TargetAngle = -45 end)
	PH.trace(tray, name .. "-tray")
end
lane("Slow", 0, 1.5)
lane("Fast", 40, 3)
PH.run()
