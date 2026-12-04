-- physics: frames=42 context=server tags=fuzz,reduction,composite,planeconstraint,contact,chaotic studio-version=0.747
workspace.Gravity = 196.2
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Rubber })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0)
local body = PH.part({ Name = "body", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Ice })
body.Size = Vector3.new(2, 5, 5)
body.CFrame = CFrame.new(0, 2, 0)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false, Material = Enum.Material.Metal, CustomPhysicalProperties = PhysicalProperties.new(0.7, 1.2, 0.25, 1, 50) })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(4, 3, 0) * CFrame.Angles(math.rad(-15), math.rad(90), math.rad(-15))
do
	local c = Instance.new("PlaneConstraint")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0.5, -0.5, 0)
	first.Orientation = Vector3.new(5, -45, 0)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.Parent = body
end
body.AssemblyLinearVelocity = Vector3.new(0.5, -8, 0)
PH.run()
