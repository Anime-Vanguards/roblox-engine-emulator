-- physics: frames=90 context=server tags=fuzz,reduction,composite,plane,linearvelocity,contact,chaotic studio-version=0.747
workspace.Gravity = 196.2
local body = PH.part({ Name = "body", Material = Enum.Material.SmoothPlastic })
body.Size = Vector3.new(5, 1.5, 1.5)
body.CFrame = CFrame.new(0, 2, 0) * CFrame.Angles(0, 0, math.rad(5))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(2, 4, 1) * CFrame.Angles(math.rad(30), 0, 0)
do
	local c = Instance.new("Plane")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0.5, 0, 0)
	first.Orientation = Vector3.new(30, 5, 0)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.Parent = body
end
do
	local c = Instance.new("LinearVelocity")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0.5, 0, 0)
	first.Orientation = Vector3.new(30, 0, 5)
	c.Attachment0 = first
	c.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
	c.RelativeTo = Enum.ActuatorRelativeTo.Attachment0
	c.VectorVelocity = Vector3.new(-12, 8, 8)
	c.LineVelocity = -3
	c.PlaneVelocity = Vector2.new(0.5, -12)
	c.MaxForce = 2000
	c.ForceLimitsEnabled = true
	c.Parent = body
end
PH.run()
