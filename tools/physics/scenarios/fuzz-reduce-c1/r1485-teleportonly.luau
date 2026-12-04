-- physics: frames=54 context=server tags=fuzz,reduction,composite,mutation,torque,contact,edit-teleport-absolute,edit-resize,edit-teleport-into,chaotic studio-version=0.747
workspace.Gravity = 196.2
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Metal, CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0.8, 1, 100) })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0) * CFrame.Angles(0, 0, math.rad(15))
local body = PH.part({ Name = "body", ClassName = "WedgePart", Material = Enum.Material.Concrete })
body.Size = Vector3.new(1.5, 1.5, 0.5)
body.CFrame = CFrame.new(0, 1, 0) * CFrame.Angles(math.rad(-15), 0, 0)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local d1 = PH.part({ Name = "d1", ClassName = "WedgePart" })
d1.Size = Vector3.new(5, 3, 1)
d1.CFrame = CFrame.new(-2, 4, 1) * CFrame.Angles(0, math.rad(5), math.rad(5))
d1:SetNetworkOwner(nil)
local d2 = PH.part({ Name = "d2", ClassName = "WedgePart", Material = Enum.Material.Rubber })
d2.Size = Vector3.new(5, 1, 2)
d2.CFrame = CFrame.new(0, 6, -1) * CFrame.Angles(math.rad(-45), math.rad(90), math.rad(30))
d2:SetNetworkOwner(nil)
PH.trace(d2, "d2")
do
	local c = Instance.new("Torque")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0, 0.5, 0)
	first.Orientation = Vector3.new(30, 0, -15)
	c.Attachment0 = first
	c.Torque = Vector3.new(24, -3, -3)
	c.RelativeTo = Enum.ActuatorRelativeTo.Attachment0
	c.Parent = body
end
body.AssemblyAngularVelocity = Vector3.new(0, 0, -8)
PH.at(3, function() body.CFrame = body.CFrame - Vector3.new(0, 0.5, 0) end)
PH.run()
