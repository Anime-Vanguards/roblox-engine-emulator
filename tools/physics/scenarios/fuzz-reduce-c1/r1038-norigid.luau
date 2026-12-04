-- physics: frames=12 context=client tags=fuzz,reduction,alignposition studio-version=0.747
workspace.Gravity = 12
local body = PH.part({ Name = "body", CanCollide = false, Material = Enum.Material.Ice, CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.5, 0.25, 1, 1) })
body.Size = Vector3.new(0.2, 2, 2)
body.CFrame = CFrame.new(0, 20, 0) * CFrame.Angles(math.rad(-45), math.rad(-15), math.rad(5))
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false, Material = Enum.Material.SmoothPlastic })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(1, 20, 0) * CFrame.Angles(math.rad(30), 0, math.rad(90))
do
	local c = Instance.new("AlignPosition")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0.5, 0, 0)
	first.Orientation = Vector3.new(-15, -15, -45)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.Mode = Enum.PositionAlignmentMode.OneAttachment
	c.Position = Vector3.new(8, 17, 8)
	c.MaxVelocity = 12
	c.MaxForce = 256
	c.Responsiveness = 96
	c.RigidityEnabled = false
	c.ApplyAtCenterOfMass = false
	c.Parent = body
end
PH.run()
