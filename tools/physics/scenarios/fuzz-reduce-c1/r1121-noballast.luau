-- physics: frames=18 context=client tags=fuzz,reduction,animationconstraint studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body", Shape = Enum.PartType.Cylinder, CanCollide = false, Material = Enum.Material.SmoothPlastic })
body.Size = Vector3.new(2, 0.2, 0.2)
body.CFrame = CFrame.new(0, 12, 0) * CFrame.Angles(math.rad(-45), math.rad(5), math.rad(5))
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false, Material = Enum.Material.Ice })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(1, 13, 1) * CFrame.Angles(math.rad(-45), math.rad(-15), math.rad(5))
do
	local c = Instance.new("AnimationConstraint")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0, 0, 0.5)
	first.Orientation = Vector3.new(-45, 30, 0)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.IsKinematic = false
	c.LinearStrength = 0.9
	c.AngularStrength = 0.5
	c.LinearDamping = 0.1
	c.AngularDamping = 0.5
	c.MaxForce = 4
	c.MaxTorque = 256
	c.Parent = body
end
PH.run()
