-- physics: frames=18 context=server tags=fuzz,reduction,nocollisionconstraint studio-version=0.747
workspace.Gravity = 24
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Glass })
floor.Size = Vector3.new(40, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0)
local body = PH.part({ Name = "body", ClassName = "TrussPart", Material = Enum.Material.Ice, CustomPhysicalProperties = PhysicalProperties.new(1, 1.2, 0.8, 100, 0) })
body.Size = Vector3.new(2, 200, 2)
body.CFrame = CFrame.new(0, 2, 0) * CFrame.Angles(math.rad(-15), math.rad(30), math.rad(-45))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local ballast = PH.part({ Name = "ballast", ClassName = "TrussPart", Material = Enum.Material.Glass })
ballast.Size = Vector3.new(2, 2, 2)
ballast.CFrame = CFrame.new(2, 2.5, 0) * CFrame.Angles(math.rad(-45), math.rad(-45), math.rad(-15))
ballast:SetNetworkOwner(nil)
do
	local c = Instance.new("NoCollisionConstraint")
	c.Part0, c.Part1 = body, floor
	c.Parent = body
end
do
	local c = Instance.new("WeldConstraint")
	c.Part0, c.Part1 = body, ballast
	c.Parent = body
end
do
	local c = Instance.new("BodyThrust")
	c.Force = Vector3.new(-12, 24, -12)
	c.Location = Vector3.new(0.1, 0.1, 0.1)
	c.Parent = body
end
body.AssemblyLinearVelocity = Vector3.new(4, 0.5, -2)
PH.run()
