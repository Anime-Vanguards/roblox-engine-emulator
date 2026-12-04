-- physics: frames=54 context=server tags=fuzz,reduction,composite,plane,bodyforce,contact,chaotic studio-version=0.747
workspace.Gravity = 196.2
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
do
	local c = Instance.new("Plane")
	local first = Instance.new("Attachment", body)
	first.Orientation = Vector3.new(0, -45, 30)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.Parent = body
end
do
	local c = Instance.new("BodyForce")
	c.Force = Vector3.new(0.5, -3, 0.5)
	c.Parent = body
end
PH.run()
