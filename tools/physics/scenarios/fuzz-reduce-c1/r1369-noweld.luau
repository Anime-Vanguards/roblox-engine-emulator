-- physics: frames=90 context=server tags=fuzz,reduction,composite,animationconstraint,contact,weldconstraint,chaotic studio-version=0.747
workspace.Gravity = 96
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Wood, CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.125, 1, 0, 100) })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0)
local body = PH.part({ Name = "body", ClassName = "TrussPart", Material = Enum.Material.Rubber, CustomPhysicalProperties = PhysicalProperties.new(5, 0.5, 0, 0, 1) })
body.Size = Vector3.new(2, 2, 2)
body.CFrame = CFrame.new(0, 4, 0) * CFrame.Angles(math.rad(30), 0, math.rad(-15))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", CanCollide = false, Material = Enum.Material.Rubber, CustomPhysicalProperties = PhysicalProperties.new(1, 1.2, 0.25, 50, 0) })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(4, 6, 1) * CFrame.Angles(math.rad(-45), math.rad(-15), 0)
pivot:SetNetworkOwner(nil)
PH.trace(pivot, "pivot")
local d1 = PH.part({ Name = "d1", ClassName = "CornerWedgePart", Material = Enum.Material.Rubber })
d1.Size = Vector3.new(3, 1, 1.5)
d1.CFrame = CFrame.new(-2, 7, 2) * CFrame.Angles(0, math.rad(30), math.rad(5))
d1:SetNetworkOwner(nil)
local d2 = PH.part({ Name = "d2", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Metal })
d2.Size = Vector3.new(3, 1, 1)
d2.CFrame = CFrame.new(-3, 9, -1) * CFrame.Angles(math.rad(90), 0, 0)
d2:SetNetworkOwner(nil)
local d3 = PH.part({ Name = "d3", Material = Enum.Material.Wood })
d3.Size = Vector3.new(1.5, 1.5, 2)
d3.CFrame = CFrame.new(3, 11, -1) * CFrame.Angles(0, 0, math.rad(5))
d3:SetNetworkOwner(nil)
local d4 = PH.part({ Name = "d4", ClassName = "WedgePart", Material = Enum.Material.Ice })
d4.Size = Vector3.new(3, 1, 5)
d4.CFrame = CFrame.new(0, 13, -1) * CFrame.Angles(0, math.rad(90), math.rad(5))
d4:SetNetworkOwner(nil)
PH.trace(d4, "d4")
local ballast = PH.part({ Name = "ballast", Material = Enum.Material.Concrete })
ballast.Size = Vector3.new(1, 1, 1)
ballast.CFrame = CFrame.new(2, 4.5, 0)
ballast:SetNetworkOwner(nil)
do
	local c = Instance.new("AnimationConstraint")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0, 0, 0.5)
	first.Orientation = Vector3.new(-15, -15, -45)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.IsKinematic = true
	c.LinearStrength = 0.1
	c.AngularStrength = 1
	c.LinearDamping = 0
	c.AngularDamping = 0.9
	c.MaxForce = 256
	c.MaxTorque = 4
	c.Parent = body
end
body.AssemblyLinearVelocity = Vector3.new(4, 0.5, 12)
PH.run()
