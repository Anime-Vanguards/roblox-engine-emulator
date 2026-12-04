-- physics: frames=54 context=server tags=fuzz,reduction,composite,plane,torque,contact,chaotic studio-version=0.747
workspace.Gravity = 196.2
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Concrete })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0)
local body = PH.part({ Name = "body", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Metal, CustomPhysicalProperties = PhysicalProperties.new(5, 1.2, 1, 50, 50) })
body.Size = Vector3.new(5, 1.5, 1.5)
body.CFrame = CFrame.new(0, 1, 0) * CFrame.Angles(math.rad(5), math.rad(90), math.rad(-45))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", CanCollide = false, Material = Enum.Material.Concrete, CustomPhysicalProperties = PhysicalProperties.new(0.7, 1.2, 1, 0, 1) })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(2, 1, 1) * CFrame.Angles(math.rad(-45), math.rad(-15), 0)
pivot:SetNetworkOwner(nil)
PH.trace(pivot, "pivot")
local d1 = PH.part({ Name = "d1", Shape = Enum.PartType.Ball, Material = Enum.Material.Wood })
d1.Size = Vector3.new(1, 1, 1)
d1.CFrame = CFrame.new(-3, 4, 1) * CFrame.Angles(math.rad(-15), math.rad(90), 0)
d1:SetNetworkOwner(nil)
local d2 = PH.part({ Name = "d2", Shape = Enum.PartType.Cylinder, Material = Enum.Material.SmoothPlastic, CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.125, 0.25, 50, 0) })
d2.Size = Vector3.new(3, 5, 5)
d2.CFrame = CFrame.new(3, 6, 1) * CFrame.Angles(0, math.rad(5), math.rad(5))
d2:SetNetworkOwner(nil)
PH.trace(d2, "d2")
do
	local c = Instance.new("Plane")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(-0.5, -0.5, 0)
	first.Orientation = Vector3.new(90, 0, -45)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.Parent = body
end
PH.run()
