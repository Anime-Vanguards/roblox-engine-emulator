-- physics: frames=42 context=client tags=fuzz,reduction,composite,animationconstraint,alignorientation studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body", Shape = Enum.PartType.Cylinder, CanCollide = false, Material = Enum.Material.Ice, CustomPhysicalProperties = PhysicalProperties.new(0.1, 0, 1, 1, 50) })
body.Size = Vector3.new(5, 0.5, 0.5)
body.CFrame = CFrame.new(0, 20, 0) * CFrame.Angles(math.rad(-45), math.rad(90), math.rad(-15))
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false, Material = Enum.Material.Wood, CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.5, 0.8, 50, 50) })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(4, 21, 1) * CFrame.Angles(math.rad(30), 0, math.rad(5))
do
	local c = Instance.new("AlignOrientation")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(-0.5, -0.5, -0.5)
	first.Orientation = Vector3.new(-45, 5, 30)
	c.Attachment0 = first
	c.Mode = Enum.OrientationAlignmentMode.TwoAttachment
	c.CFrame = CFrame.Angles(math.rad(80), math.rad(45), 0)
	c.MaxAngularVelocity = 32
	c.MaxTorque = 4
	c.Responsiveness = 12
	c.RigidityEnabled = false
	c.Parent = body
end
PH.run()
