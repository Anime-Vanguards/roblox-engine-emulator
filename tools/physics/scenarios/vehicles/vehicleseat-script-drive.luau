-- physics: frames=240 context=server tags=vehicle-seat,vehicle,hinge,motor,car
-- A car driven the way game scripts drive one: script writes the VehicleSeat's ThrottleFloat and SteerFloat (forward from PH20, steer left from PH90, reverse from PH160) and, every frame, reads them back to set four motor hinges' AngularVelocity and the two front steering hinges' servo TargetAngle. The seat itself drives nothing.
local V = Vector3.new
workspace.Gravity = 196.2
local function attach(part, cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = part
	return a
end
PH.part({ Name = "Ground", Size = V(300, 2, 300), CFrame = CFrame.new(0, -1, 0), Anchored = true })
local chassis = PH.part({ Name = "Chassis", Size = V(4, 1, 7), CFrame = CFrame.new(0, 2, 0) })
local seat = PH.part({ ClassName = "VehicleSeat", Name = "Seat", Size = V(2, 1, 2), CFrame = CFrame.new(0, 3, 0) })
local weld = Instance.new("WeldConstraint")
weld.Part0, weld.Part1 = chassis, seat
weld.Parent = seat
local drives, steers = {}, {}
for _, corner in { V(2.6, 0, -2.5), V(-2.6, 0, -2.5), V(2.6, 0, 2.5), V(-2.6, 0, 2.5) } do
	local front = corner.Z < 0
	local mount = chassis
	if front then
		mount = PH.part({ Name = "Knuckle", Size = V(0.4, 0.4, 0.4), CFrame = CFrame.new(corner + V(-0.3 * math.sign(corner.X), 2, 0)), CanCollide = false })
		local steer = Instance.new("HingeConstraint")
		steer.Attachment0 = attach(chassis, CFrame.new(corner.X - 0.3 * math.sign(corner.X), 0, corner.Z) * CFrame.Angles(0, 0, math.pi / 2))
		steer.Attachment1 = attach(mount, CFrame.Angles(0, 0, math.pi / 2))
		steer.ActuatorType = Enum.ActuatorType.Servo
		steer.ServoMaxTorque = 20000
		steer.AngularSpeed = 4
		steer.Parent = chassis
		table.insert(steers, steer)
	end
	local wheel = PH.part({ Name = "Wheel", Shape = Enum.PartType.Cylinder, Size = V(0.8, 2, 2), CFrame = CFrame.new(corner + V(0, 1, 0)) })
	local hinge = Instance.new("HingeConstraint")
	local offset = front and CFrame.new(0.3 * math.sign(corner.X), -1, 0) or CFrame.new(corner.X, -1, corner.Z)
	hinge.Attachment0 = attach(mount, offset)
	hinge.Attachment1 = attach(wheel, CFrame.identity)
	hinge.ActuatorType = Enum.ActuatorType.Motor
	hinge.MotorMaxTorque = 3000
	hinge.Parent = chassis
	table.insert(drives, hinge)
	PH.trace(wheel)
end
PH.trace(chassis)
for frame = 1, 239 do
	PH.at(frame, function()
		for _, d in drives do d.AngularVelocity = seat.ThrottleFloat * 12 end
		for _, s in steers do s.TargetAngle = seat.SteerFloat * 25 end
	end)
end
PH.at(20, function() seat.ThrottleFloat = 1 end)
PH.at(90, function() seat.SteerFloat = -1 end)
PH.at(160, function() seat.ThrottleFloat = -1 seat.SteerFloat = 0 end)
PH.run()
