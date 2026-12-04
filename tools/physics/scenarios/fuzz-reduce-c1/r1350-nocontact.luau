-- physics: frames=42 context=server tags=fuzz,reduction,composite,prismaticconstraint,torque,contact,weldconstraint,chaotic studio-version=0.747
workspace.Gravity = 196.2
local body = PH.part({ Name = "body", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Concrete, CustomPhysicalProperties = PhysicalProperties.new(5, 0.5, 0, 100, 100) })
body.Size = Vector3.new(2, 3, 3)
body.CFrame = CFrame.new(0, 4, 0) * CFrame.Angles(math.rad(-15), 0, math.rad(90))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false, Material = Enum.Material.SmoothPlastic })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(4, 4, 0) * CFrame.Angles(math.rad(90), 0, math.rad(90))
local ballast = PH.part({ Name = "ballast", Material = Enum.Material.Ice })
ballast.Size = Vector3.new(1, 1, 1)
ballast.CFrame = CFrame.new(2, 4.5, 0) * CFrame.Angles(math.rad(5), math.rad(-45), math.rad(90))
ballast:SetNetworkOwner(nil)
do
	local c = Instance.new("PrismaticConstraint")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0, 0.5, 0)
	first.Orientation = Vector3.new(0, 0, -45)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.ActuatorType = Enum.ActuatorType.None
	c.LimitsEnabled = false
	c.LowerLimit = -24
	c.UpperLimit = 24
	c.Velocity = -3
	c.MotorMaxForce = 64
	c.TargetPosition = 2
	c.ServoMaxForce = 64
	c.Speed = 32
	c.Parent = body
end
do
	local c = Instance.new("Torque")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0.5, 0, -0.5)
	first.Orientation = Vector3.new(0, 0, 90)
	c.Attachment0 = first
	c.Torque = Vector3.new(-12, -12, 8)
	c.RelativeTo = Enum.ActuatorRelativeTo.Attachment0
	c.Parent = body
end
do
	local c = Instance.new("WeldConstraint")
	c.Part0, c.Part1 = body, ballast
	c.Parent = body
end
body.AssemblyLinearVelocity = Vector3.new(12, 0, 4)
PH.run()
