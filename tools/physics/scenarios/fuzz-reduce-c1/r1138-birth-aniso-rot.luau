-- physics: frames=12 context=server tags=fuzz,reduction,angularvelocity,birth
-- Birth-frame probe for MOVERS-O: a CanCollide-false block of size 3, 1, 0.5 driven by AngularVelocity (World, target (8,2,-3), MaxTorque 256) from creation, zero gravity, rotated (0.4, 0.9, -0.3). Captured at creation residues 0-3, so the birth frame's fine starts vary.
workspace.Gravity = 0
local body = PH.part({ Name = "body", CanCollide = false, CustomPhysicalProperties = PhysicalProperties.new(5, 0.3, 0.5, 1, 1) })
body.Size = Vector3.new(3, 1, 0.5)
body.CFrame = CFrame.new(0, 16, 0) * CFrame.Angles(0.4, 0.9, -0.3)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
do
	local c = Instance.new("AngularVelocity")
	c.Attachment0 = Instance.new("Attachment", body)
	c.RelativeTo = Enum.ActuatorRelativeTo.World
	c.AngularVelocity = Vector3.new(8, 2, -3)
	c.MaxTorque = 256
	c.Parent = body
end
PH.run()
