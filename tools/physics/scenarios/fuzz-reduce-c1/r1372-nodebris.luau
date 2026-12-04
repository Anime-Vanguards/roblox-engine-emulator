-- physics: frames=42 context=server tags=fuzz,reduction,composite,vectorforce,contact,chaotic studio-version=0.747
workspace.Gravity = 196.2
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Rubber })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0)
local body = PH.part({ Name = "body", ClassName = "CornerWedgePart", Material = Enum.Material.Rubber })
body.Size = Vector3.new(1, 3, 2)
body.CFrame = CFrame.new(0, 4, 0) * CFrame.Angles(math.rad(30), math.rad(-45), math.rad(30))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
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
