-- physics: frames=30 context=server tags=fuzz,reduction,composite,rodconstraint,bodyvelocity,contact studio-version=0.747
workspace.Gravity = 96
local body = PH.part({ Name = "body", Material = Enum.Material.Rubber })
body.Size = Vector3.new(1.5, 1.5, 0.5)
body.CFrame = CFrame.new(0, 2, 0) * CFrame.Angles(math.rad(90), math.rad(5), math.rad(90))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false, Material = Enum.Material.Ice })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(1, 3, 1) * CFrame.Angles(math.rad(30), math.rad(-15), math.rad(-45))
do
	local c = Instance.new("RodConstraint")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0.5, -0.5, 0.5)
	first.Orientation = Vector3.new(30, 0, 5)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.Length = 5
	c.LimitsEnabled = false
	c.LimitAngle0 = 15
	c.LimitAngle1 = 5
	c.Parent = body
end
do
	local c = Instance.new("BodyVelocity")
	c.Velocity = Vector3.new(8, 24, 24)
	c.MaxForce = Vector3.new(4, 4, 2000)
	c.P = 12
	c.Parent = body
end
PH.run()
