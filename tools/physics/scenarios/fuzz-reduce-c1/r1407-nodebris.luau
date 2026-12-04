-- physics: frames=54 context=server tags=fuzz,reduction,composite,lineforce,contact studio-version=0.747
workspace.Gravity = 196.2
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Rubber, CustomPhysicalProperties = PhysicalProperties.new(5, 0.125, 0.8, 0, 1) })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0)
local body = PH.part({ Name = "body", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Glass })
body.Size = Vector3.new(2, 5, 5)
body.CFrame = CFrame.new(0, 4, 0) * CFrame.Angles(math.rad(5), math.rad(90), math.rad(90))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
do
	local c = Instance.new("LineForce")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(-0.5, 0, 0)
	first.Orientation = Vector3.new(30, 30, 90)
	c.Attachment0 = first
	c.Magnitude = 8
	c.MaxForce = 2000
	c.InverseSquareLaw = true
	c.ReactionForceEnabled = true
	c.ApplyAtCenterOfMass = false
	c.Parent = body
end
body.AssemblyAngularVelocity = Vector3.new(0, 12, 4)
PH.run()
