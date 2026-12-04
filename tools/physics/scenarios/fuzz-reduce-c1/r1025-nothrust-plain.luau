-- physics: frames=54 context=client tags=fuzz,reduction,springconstraint studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body", Shape = Enum.PartType.Ball, CanCollide = false, Material = Enum.Material.Glass })
body.Size = Vector3.new(1.5, 1.5, 1.5)
body.CFrame = CFrame.new(0, 16, 0)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false, Material = Enum.Material.SmoothPlastic })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(1, 16, 1)
do
	local c = Instance.new("SpringConstraint")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(-0.5, -0.5, 0.5)
	first.Orientation = Vector3.new(90, 90, 30)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.FreeLength = 0.25
	c.Damping = 12
	c.Stiffness = 64
	c.MaxForce = 64
	c.LimitsEnabled = true
	c.MinLength = 0.25
	c.MaxLength = 13
	c.Parent = body
end
PH.run()
