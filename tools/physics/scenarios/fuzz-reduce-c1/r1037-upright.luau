-- physics: frames=30 context=client tags=fuzz,reduction,angularvelocity studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body", Shape = Enum.PartType.Cylinder, CanCollide = false, Material = Enum.Material.Ice })
body.Size = Vector3.new(1.5, 5, 5)
body.CFrame = CFrame.new(0, 20, 0) * CFrame.Angles(math.rad(-45), math.rad(30), math.rad(90))
PH.trace(body, "body")
do
	local c = Instance.new("AngularVelocity")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(-0.5, 0, 0.5)
	first.Orientation = Vector3.new(0, 30, 30)
	c.Attachment0 = first
	c.RelativeTo = Enum.ActuatorRelativeTo.Attachment0
	c.AngularVelocity = Vector3.new(-12, 0.5, 24)
	c.MaxTorque = 4
	c.Parent = body
end
body.AssemblyAngularVelocity = Vector3.new(0, 0, 0.5)
PH.run()
