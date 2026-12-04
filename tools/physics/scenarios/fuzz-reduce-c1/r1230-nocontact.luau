-- physics: frames=90 context=server tags=fuzz,reduction,composite,cylindricalconstraint,bodyforce,contact,chaotic studio-version=0.747
workspace.Gravity = 196.2
local body = PH.part({ Name = "body", ClassName = "WedgePart", Material = Enum.Material.Concrete })
body.Size = Vector3.new(5, 1.5, 5)
body.CFrame = CFrame.new(0, 4, 0) * CFrame.Angles(math.rad(5), math.rad(-45), math.rad(-45))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false, Material = Enum.Material.Metal, CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.5, 0.25, 50, 100) })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(1, 5, 1) * CFrame.Angles(0, math.rad(-45), math.rad(-45))
do
	local c = Instance.new("CylindricalConstraint")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0, 0, -0.5)
	first.Orientation = Vector3.new(0, 0, 30)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.ActuatorType = Enum.ActuatorType.None
	c.LimitsEnabled = true
	c.LowerLimit = -3
	c.UpperLimit = 1
	c.Velocity = 0.5
	c.MotorMaxForce = 64
	c.TargetPosition = 2
	c.ServoMaxForce = 64
	c.Speed = 32
	c.AngularActuatorType = Enum.ActuatorType.None
	c.AngularLimitsEnabled = true
	c.LowerAngle = -45
	c.UpperAngle = 30
	c.MotorMaxTorque = 16
	c.AngularVelocity = 8
	c.ServoMaxTorque = 2000
	c.AngularSpeed = 1
	c.TargetAngle = 5
	c.InclinationAngle = 30
	c.Parent = body
end
do
	local c = Instance.new("BodyForce")
	c.Force = Vector3.new(24, -3, -3)
	c.Parent = body
end
body.AssemblyLinearVelocity = Vector3.new(-2, -2, 0)
body.AssemblyAngularVelocity = Vector3.new(-2, -2, 12)
PH.run()
