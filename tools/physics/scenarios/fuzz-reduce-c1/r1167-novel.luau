-- physics: frames=54 context=server tags=fuzz,reduction,bodyposition studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body", Shape = Enum.PartType.Ball, CanCollide = false })
body.Size = Vector3.new(0.2, 0.2, 0.2)
body.CFrame = CFrame.new(0, 16, 0) * CFrame.Angles(0, 0, math.rad(30))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local ballast = PH.part({ Name = "ballast", ClassName = "CornerWedgePart", CanCollide = false, Material = Enum.Material.Rubber })
ballast.Size = Vector3.new(1, 1, 1)
ballast.CFrame = CFrame.new(2, 16.5, 0) * CFrame.Angles(math.rad(5), math.rad(5), math.rad(30))
ballast:SetNetworkOwner(nil)
do
	local c = Instance.new("BodyPosition")
	c.Position = Vector3.new(0.5, 13, -3)
	c.P = 4
	c.D = 96
	c.MaxForce = Vector3.new(16, 256, 16)
	c.Parent = body
end
do
	local c = Instance.new("WeldConstraint")
	c.Part0, c.Part1 = body, ballast
	c.Parent = body
end
do
	local c = Instance.new("VectorForce")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0, 0.5, -0.5)
	first.Orientation = Vector3.new(90, 0, 90)
	c.Attachment0 = first
	c.Force = Vector3.new(24, -12, 0.5)
	c.RelativeTo = Enum.ActuatorRelativeTo.World
	c.ApplyAtCenterOfMass = true
	c.Parent = body
end
PH.run()
