-- physics: frames=90 context=server tags=fuzz,reduction,composite,cylindricalconstraint,bodyforce,contact,chaotic studio-version=0.747
workspace.Gravity = 196.2
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Rubber, CustomPhysicalProperties = PhysicalProperties.new(0.7, 1.2, 0.8, 1, 0) })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0) * CFrame.Angles(0, 0, math.rad(-10))
local body = PH.part({ Name = "body", ClassName = "WedgePart", Material = Enum.Material.Concrete })
body.Size = Vector3.new(5, 1.5, 5)
body.CFrame = CFrame.new(0, 4, 0) * CFrame.Angles(math.rad(5), math.rad(-45), math.rad(-45))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false, Material = Enum.Material.Metal, CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.5, 0.25, 50, 100) })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(1, 5, 1) * CFrame.Angles(0, math.rad(-45), math.rad(-45))
local d1 = PH.part({ Name = "d1", Shape = Enum.PartType.Ball, Material = Enum.Material.Glass })
d1.Size = Vector3.new(3, 3, 3)
d1.CFrame = CFrame.new(-3, 7, -2) * CFrame.Angles(math.rad(30), math.rad(-15), math.rad(-45))
d1:SetNetworkOwner(nil)
local d2 = PH.part({ Name = "d2", ClassName = "CornerWedgePart", Material = Enum.Material.Concrete, CustomPhysicalProperties = PhysicalProperties.new(5, 1.2, 0, 100, 1) })
d2.Size = Vector3.new(3, 1.5, 2)
d2.CFrame = CFrame.new(3, 9, -1) * CFrame.Angles(math.rad(30), math.rad(-15), math.rad(90))
d2:SetNetworkOwner(nil)
local d3 = PH.part({ Name = "d3", Material = Enum.Material.Concrete })
d3.Size = Vector3.new(2, 3, 1)
d3.CFrame = CFrame.new(2, 11, -2) * CFrame.Angles(0, math.rad(5), math.rad(90))
d3:SetNetworkOwner(nil)
local d4 = PH.part({ Name = "d4", ClassName = "WedgePart", Material = Enum.Material.Ice, CustomPhysicalProperties = PhysicalProperties.new(0.1, 1.2, 1, 0, 50) })
d4.Size = Vector3.new(1, 5, 2)
d4.CFrame = CFrame.new(-1, 13, 0) * CFrame.Angles(math.rad(30), 0, 0)
d4:SetNetworkOwner(nil)
PH.trace(d4, "d4")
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
body.AssemblyLinearVelocity = Vector3.new(-2, -2, 0)
body.AssemblyAngularVelocity = Vector3.new(-2, -2, 12)
PH.run()
