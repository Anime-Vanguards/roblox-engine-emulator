-- physics: frames=54 context=server tags=fuzz,reduction,angularvelocity studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body", Shape = Enum.PartType.Cylinder, CanCollide = false, Material = Enum.Material.Ice, CustomPhysicalProperties = PhysicalProperties.new(5, 1.2, 0.8, 0, 100) })
body.Size = Vector3.new(3, 1.5, 1.5)
body.CFrame = CFrame.new(0, 16, 0) * CFrame.Angles(0, math.rad(5), math.rad(30))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
do
	local c = Instance.new("AngularVelocity")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0, 0, -0.5)
	first.Orientation = Vector3.new(0, -45, 30)
	c.Attachment0 = first
	c.RelativeTo = Enum.ActuatorRelativeTo.World
	c.AngularVelocity = Vector3.new(8, 2, -3)
	c.MaxTorque = 256
	c.Parent = body
end
PH.run()
