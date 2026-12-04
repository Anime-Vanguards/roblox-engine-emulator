-- physics: frames=30 context=server tags=fuzz,reduction,torque studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body", CanCollide = false, CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.125, 0, 0, 1) })
body.Size = Vector3.new(2, 0.5, 0.5)
body.CFrame = CFrame.new(0, 16, 0) * CFrame.Angles(0, math.rad(-15), math.rad(-15))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
do
	local c = Instance.new("Torque")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0, 0.5, 0)
	first.Orientation = Vector3.new(0, 0, 90)
	c.Attachment0 = first
	c.Torque = Vector3.new(-12, 24, -3)
	c.RelativeTo = Enum.ActuatorRelativeTo.World
	c.Enabled = false
	c.Parent = body
	PH.at(3, function() c.Enabled = true end)
end
PH.run()
