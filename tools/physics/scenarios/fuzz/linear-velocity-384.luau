-- physics: frames=1 context=client tags=fuzz,linearvelocity studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body" })
body.Size = Vector3.new(1, 1, 1)
body.CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(7))
PH.trace(body, "body")
do
	local c = Instance.new("LinearVelocity")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(-0.5, 0, 0.5)
	c.Attachment0 = first
	c.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	c.PlaneVelocity = Vector2.new(-6, 0)
	c.Parent = body
end
PH.run()
