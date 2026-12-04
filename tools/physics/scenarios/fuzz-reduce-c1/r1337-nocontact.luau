-- physics: frames=90 context=server tags=fuzz,reduction,composite,prismaticconstraint,bodythrust,contact,chaotic studio-version=0.747
workspace.Gravity = 196.2
local body = PH.part({ Name = "body", ClassName = "CornerWedgePart", Material = Enum.Material.SmoothPlastic, CustomPhysicalProperties = PhysicalProperties.new(0.1, 0.125, 0.8, 0, 50) })
body.Size = Vector3.new(2, 0.5, 0.5)
body.CFrame = CFrame.new(0, 2, 0) * CFrame.Angles(math.rad(5), math.rad(30), 0)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false, Material = Enum.Material.SmoothPlastic, CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.125, 0.25, 100, 100) })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(2, 3, 0) * CFrame.Angles(math.rad(90), math.rad(90), math.rad(90))
do
	local c = Instance.new("PrismaticConstraint")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0, 0, -0.5)
	first.Orientation = Vector3.new(90, 5, -45)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.ActuatorType = Enum.ActuatorType.None
	c.LimitsEnabled = false
	c.LowerLimit = -1
	c.UpperLimit = 24
	c.Velocity = 8
	c.MotorMaxForce = 16
	c.TargetPosition = 8
	c.ServoMaxForce = 256
	c.Speed = 12
	c.Parent = body
end
do
	local c = Instance.new("BodyThrust")
	c.Force = Vector3.new(-12, 2, -12)
	c.Location = Vector3.new(0.9, 0.9, 0.1)
	c.Parent = body
end
body.AssemblyLinearVelocity = Vector3.new(0, 0.5, 12)
body.AssemblyAngularVelocity = Vector3.new(-2, 0.5, 0.5)
PH.run()
