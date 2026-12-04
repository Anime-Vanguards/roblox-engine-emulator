-- physics: frames=42 context=server tags=fuzz,reduction,composite,vectorforce,contact,chaotic studio-version=0.747
workspace.Gravity = 196.2
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Rubber })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0)
local body = PH.part({ Name = "body", ClassName = "CornerWedgePart", Material = Enum.Material.Rubber })
body.Size = Vector3.new(1, 3, 2)
body.CFrame = CFrame.new(0, 4, 0)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local d1 = PH.part({ Name = "d1", ClassName = "TrussPart", Material = Enum.Material.Ice, CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.5, 1, 1, 1) })
d1.Size = Vector3.new(2, 2, 2)
d1.CFrame = CFrame.new(3, 7, 0) * CFrame.Angles(0, math.rad(-45), 0)
d1:SetNetworkOwner(nil)
local d2 = PH.part({ Name = "d2", Material = Enum.Material.Ice, CustomPhysicalProperties = PhysicalProperties.new(0.1, 0.125, 0.25, 100, 50) })
d2.Size = Vector3.new(0.5, 5, 1.5)
d2.CFrame = CFrame.new(-3, 9, -2) * CFrame.Angles(0, 0, math.rad(90))
d2:SetNetworkOwner(nil)
local d3 = PH.part({ Name = "d3", ClassName = "CornerWedgePart", Material = Enum.Material.Concrete })
d3.Size = Vector3.new(1, 2, 1)
d3.CFrame = CFrame.new(-3, 11, -2) * CFrame.Angles(0, math.rad(5), math.rad(30))
d3:SetNetworkOwner(nil)
local d4 = PH.part({ Name = "d4", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Concrete })
d4.Size = Vector3.new(1.5, 1, 1)
d4.CFrame = CFrame.new(0, 13, -1) * CFrame.Angles(math.rad(5), 0, 0)
d4:SetNetworkOwner(nil)
PH.trace(d4, "d4")
do
	local c = Instance.new("VectorForce")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0, 0.5, -0.5)
	first.Orientation = Vector3.new(90, 90, -15)
	c.Attachment0 = first
	c.Force = Vector3.new(24, 2, -3)
	c.RelativeTo = Enum.ActuatorRelativeTo.Attachment0
	c.ApplyAtCenterOfMass = true
	c.Parent = body
end
PH.run()
