-- physics: frames=54 context=server tags=fuzz,reduction,composite,angularvelocity,contact,chaotic studio-version=0.747
workspace.Gravity = 196.2
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Glass })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0)
local body = PH.part({ Name = "body", Material = Enum.Material.Rubber })
body.Size = Vector3.new(2, 0.5, 1)
body.CFrame = CFrame.new(0, 1, 0) * CFrame.Angles(0, math.rad(-45), math.rad(30))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
do
	local c = Instance.new("AngularVelocity")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0.5, 0, 0)
	first.Orientation = Vector3.new(-45, 90, 0)
	c.Attachment0 = first
	c.RelativeTo = Enum.ActuatorRelativeTo.Attachment0
	c.AngularVelocity = Vector3.new(0.5, 0.5, -12)
	c.MaxTorque = 2000
	c.Parent = body
end
body.AssemblyLinearVelocity = Vector3.new(0, 0.5, 4)
body.AssemblyAngularVelocity = Vector3.new(-8, 0, 0)
PH.run()
