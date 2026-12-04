-- physics: frames=54 context=server tags=fuzz,reduction,composite,plane,bodyforce,contact,chaotic studio-version=0.747
workspace.Gravity = 196.2
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Rubber })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0)
local body = PH.part({ Name = "body", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Ice })
body.Size = Vector3.new(2, 5, 5)
body.CFrame = CFrame.new(0, 4, 0) * CFrame.Angles(math.rad(30), 0, math.rad(-45))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", CanCollide = false, Material = Enum.Material.Glass, CustomPhysicalProperties = PhysicalProperties.new(0.1, 0.5, 0, 100, 0) })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(2, 6, 1) * CFrame.Angles(0, 0, math.rad(90))
pivot:SetNetworkOwner(nil)
PH.trace(pivot, "pivot")
local d1 = PH.part({ Name = "d1", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Rubber, CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.125, 1, 1, 0) })
d1.Size = Vector3.new(1.5, 5, 5)
d1.CFrame = CFrame.new(-1, 7, 0) * CFrame.Angles(math.rad(-45), 0, math.rad(5))
d1:SetNetworkOwner(nil)
local d2 = PH.part({ Name = "d2", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Rubber })
d2.Size = Vector3.new(2, 1.5, 1.5)
d2.CFrame = CFrame.new(-2, 9, -2) * CFrame.Angles(math.rad(-45), math.rad(5), math.rad(90))
d2:SetNetworkOwner(nil)
PH.trace(d2, "d2")
do
	local c = Instance.new("Plane")
	local first = Instance.new("Attachment", body)
	first.Orientation = Vector3.new(0, -45, 30)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.Parent = body
end
PH.run()
