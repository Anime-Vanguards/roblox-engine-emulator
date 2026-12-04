-- physics: frames=42 context=server tags=fuzz,reduction,composite,cylindricalconstraint,torque,contact,chaotic studio-version=0.747
workspace.Gravity = 96
local body = PH.part({ Name = "body", ClassName = "CornerWedgePart", CustomPhysicalProperties = PhysicalProperties.new(0.1, 0, 0, 0, 100) })
body.Size = Vector3.new(3, 1.5, 1)
body.CFrame = CFrame.new(0, 1, 0) * CFrame.Angles(0, math.rad(5), math.rad(-15))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(1, 2, 0) * CFrame.Angles(math.rad(5), 0, math.rad(5))
do
	local c = Instance.new("CylindricalConstraint")
	local first = Instance.new("Attachment", body)
	first.Orientation = Vector3.new(5, -45, 0)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.ActuatorType = Enum.ActuatorType.Servo
	c.LimitsEnabled = false
	c.LowerLimit = -1
	c.UpperLimit = 0.25
	c.Velocity = 0.5
	c.MotorMaxForce = 16
	c.TargetPosition = -3
	c.ServoMaxForce = 4
	c.Speed = 32
	c.AngularActuatorType = Enum.ActuatorType.None
	c.AngularLimitsEnabled = false
	c.LowerAngle = -80
	c.UpperAngle = 15
	c.MotorMaxTorque = 2000
	c.AngularVelocity = -12
	c.ServoMaxTorque = 16
	c.AngularSpeed = 1
	c.TargetAngle = 80
	c.InclinationAngle = 5
	c.Parent = body
end
do
	local c = Instance.new("Torque")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0.5, 0, 0.5)
	first.Orientation = Vector3.new(-45, 30, -15)
	c.Attachment0 = first
	c.Torque = Vector3.new(2, 24, 24)
	c.RelativeTo = Enum.ActuatorRelativeTo.Attachment0
	c.Parent = body
end
body.AssemblyLinearVelocity = Vector3.new(0, -8, 0.5)
body.AssemblyAngularVelocity = Vector3.new(0.5, 0, 0.5)
PH.run()
