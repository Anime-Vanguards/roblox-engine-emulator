-- physics: frames=42 context=server tags=fuzz,reduction,composite,prismaticconstraint,torque,contact,weldconstraint,chaotic studio-version=0.747
workspace.Gravity = 196.2
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Glass })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0) * CFrame.Angles(0, 0, math.rad(-10))
local body = PH.part({ Name = "body", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Concrete, CustomPhysicalProperties = PhysicalProperties.new(5, 0.5, 0, 100, 100) })
body.Size = Vector3.new(2, 3, 3)
body.CFrame = CFrame.new(0, 4, 0) * CFrame.Angles(math.rad(-15), 0, math.rad(90))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false, Material = Enum.Material.SmoothPlastic })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(4, 4, 0) * CFrame.Angles(math.rad(90), 0, math.rad(90))
local d1 = PH.part({ Name = "d1", ClassName = "WedgePart", Material = Enum.Material.Glass })
d1.Size = Vector3.new(2, 1.5, 3)
d1.CFrame = CFrame.new(2, 7, 2) * CFrame.Angles(math.rad(90), math.rad(-15), math.rad(90))
d1:SetNetworkOwner(nil)
local d2 = PH.part({ Name = "d2" })
d2.Size = Vector3.new(1, 1, 5)
d2.CFrame = CFrame.new(-2, 9, 0) * CFrame.Angles(math.rad(90), math.rad(-45), math.rad(5))
d2:SetNetworkOwner(nil)
local d3 = PH.part({ Name = "d3", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Concrete })
d3.Size = Vector3.new(0.5, 1, 1)
d3.CFrame = CFrame.new(0, 11, 1) * CFrame.Angles(math.rad(5), math.rad(30), math.rad(30))
d3:SetNetworkOwner(nil)
local d4 = PH.part({ Name = "d4", ClassName = "TrussPart", Material = Enum.Material.Glass, CustomPhysicalProperties = PhysicalProperties.new(0.1, 0.125, 0.25, 100, 50) })
d4.Size = Vector3.new(2, 2, 2)
d4.CFrame = CFrame.new(3, 13, -1) * CFrame.Angles(math.rad(-15), math.rad(-15), 0)
d4:SetNetworkOwner(nil)
PH.trace(d4, "d4")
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
body.AssemblyLinearVelocity = Vector3.new(12, 0, 4)
PH.run()
