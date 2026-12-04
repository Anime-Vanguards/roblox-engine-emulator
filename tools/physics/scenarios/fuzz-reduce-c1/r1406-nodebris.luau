-- physics: frames=42 context=server tags=fuzz,reduction,composite,springconstraint,contact,chaotic studio-version=0.747
workspace.Gravity = 96
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Rubber })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0)
local body = PH.part({ Name = "body", ClassName = "CornerWedgePart", Material = Enum.Material.Rubber, CustomPhysicalProperties = PhysicalProperties.new(0.1, 0.125, 0.8, 0, 1) })
body.Size = Vector3.new(5, 1, 1.5)
body.CFrame = CFrame.new(0, 2, 0) * CFrame.Angles(math.rad(5), math.rad(90), math.rad(5))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", CanCollide = false })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(4, 4, 1) * CFrame.Angles(math.rad(30), 0, 0)
pivot:SetNetworkOwner(nil)
PH.trace(pivot, "pivot")
do
	local c = Instance.new("SpringConstraint")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(-0.5, -0.5, 0.5)
	first.Orientation = Vector3.new(-15, 5, 90)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.FreeLength = 24
	c.Damping = 12
	c.Stiffness = 4
	c.MaxForce = 4
	c.LimitsEnabled = true
	c.MinLength = 0.25
	c.MaxLength = 33
	c.Parent = body
end
PH.run()
