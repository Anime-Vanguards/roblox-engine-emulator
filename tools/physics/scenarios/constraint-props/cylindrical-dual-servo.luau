-- physics: frames=150 context=server tags=cylindrical,servo,responsiveness,constraint-props
-- A vertical-axis cylindrical constraint runs an angular servo to 90 degrees and a linear servo to 3 studs at the same time.
local V = Vector3.new

local function attach(part, cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = part
	return a
end

local up = CFrame.Angles(0, 0, math.pi / 2)
local column = PH.part({ Name = "Column", Size = V(1, 1, 1), Position = V(0, 10, 0), Anchored = true, CanCollide = false })
local carriage = PH.part({ Name = "Carriage", Size = V(4, 1, 1), Position = V(2, 10, 0), CanCollide = false })
local joint = Instance.new("CylindricalConstraint")
joint.Attachment0 = attach(column, up)
joint.Attachment1 = attach(carriage, CFrame.new(-2, 0, 0) * up)
joint.AngularActuatorType = Enum.ActuatorType.Servo
joint.ServoMaxTorque = 100000
joint.AngularSpeed = 6
joint.AngularResponsiveness = 20
joint.TargetAngle = 0
joint.ActuatorType = Enum.ActuatorType.Servo
joint.ServoMaxForce = 100000
joint.Speed = 8
joint.LinearResponsiveness = 20
joint.TargetPosition = 0
joint.Parent = column
PH.trace(carriage)
PH.at(20, function()
	joint.TargetAngle = 90
	joint.TargetPosition = 3
end)
PH.at(149, function()
	PH.note("angle", joint.CurrentAngle)
	PH.note("position", joint.CurrentPosition)
end)

PH.run()
