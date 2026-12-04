-- physics: frames=42 context=server tags=fuzz,reduction,composite,bodyangularvelocity,contact,weldconstraint,chaotic studio-version=0.747
workspace.Gravity = 196.2
local body = PH.part({ Name = "body", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Wood })
body.Size = Vector3.new(1, 1, 1)
body.CFrame = CFrame.new(0, 4, 0) * CFrame.Angles(math.rad(-15), math.rad(30), math.rad(-15))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local ballast = PH.part({ Name = "ballast", Shape = Enum.PartType.Ball, CanCollide = false, Material = Enum.Material.Rubber })
ballast.Size = Vector3.new(1, 1, 1)
ballast.CFrame = CFrame.new(2, 4.5, 0) * CFrame.Angles(math.rad(30), math.rad(5), math.rad(-45))
ballast:SetNetworkOwner(nil)
do
	local c = Instance.new("BodyAngularVelocity")
	c.AngularVelocity = Vector3.new(0.5, 24, -3)
	c.MaxTorque = Vector3.new(16, 2000, 16)
	c.P = 4
	c.Parent = body
end
do
	local c = Instance.new("WeldConstraint")
	c.Part0, c.Part1 = body, ballast
	c.Parent = body
end
PH.run()
