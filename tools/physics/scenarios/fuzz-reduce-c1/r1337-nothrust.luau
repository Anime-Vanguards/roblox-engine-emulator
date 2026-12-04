-- physics: frames=90 context=server tags=fuzz,reduction,composite,prismaticconstraint,bodythrust,contact,chaotic studio-version=0.747
workspace.Gravity = 196.2
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Metal })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0)
local body = PH.part({ Name = "body", ClassName = "CornerWedgePart", Material = Enum.Material.SmoothPlastic, CustomPhysicalProperties = PhysicalProperties.new(0.1, 0.125, 0.8, 0, 50) })
body.Size = Vector3.new(2, 0.5, 0.5)
body.CFrame = CFrame.new(0, 2, 0) * CFrame.Angles(math.rad(5), math.rad(30), 0)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false, Material = Enum.Material.SmoothPlastic, CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.125, 0.25, 100, 100) })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(2, 3, 0) * CFrame.Angles(math.rad(90), math.rad(90), math.rad(90))
local d1 = PH.part({ Name = "d1", ClassName = "TrussPart", Material = Enum.Material.Glass })
d1.Size = Vector3.new(2, 2, 2)
d1.CFrame = CFrame.new(1, 5, 0) * CFrame.Angles(math.rad(5), 0, math.rad(5))
d1:SetNetworkOwner(nil)
local d2 = PH.part({ Name = "d2", Material = Enum.Material.Rubber })
d2.Size = Vector3.new(3, 5, 1)
d2.CFrame = CFrame.new(3, 7, 2) * CFrame.Angles(math.rad(90), math.rad(-15), math.rad(30))
d2:SetNetworkOwner(nil)
local d3 = PH.part({ Name = "d3", ClassName = "CornerWedgePart", Material = Enum.Material.Ice })
d3.Size = Vector3.new(5, 1.5, 5)
d3.CFrame = CFrame.new(-1, 9, -2) * CFrame.Angles(math.rad(30), 0, math.rad(-45))
d3:SetNetworkOwner(nil)
local d4 = PH.part({ Name = "d4", ClassName = "TrussPart", CustomPhysicalProperties = PhysicalProperties.new(1, 0.125, 0, 0, 1) })
d4.Size = Vector3.new(2, 2, 2)
d4.CFrame = CFrame.new(-1, 11, -1) * CFrame.Angles(math.rad(5), math.rad(-45), math.rad(90))
d4:SetNetworkOwner(nil)
PH.trace(d4, "d4")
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
body.AssemblyLinearVelocity = Vector3.new(0, 0.5, 12)
body.AssemblyAngularVelocity = Vector3.new(-2, 0.5, 0.5)
PH.run()
