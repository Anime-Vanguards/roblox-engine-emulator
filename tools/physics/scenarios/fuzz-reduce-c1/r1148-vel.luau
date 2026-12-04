-- physics: frames=18 context=client tags=fuzz,reduction,bodyforce studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body", ClassName = "WedgePart", CanCollide = false })
body.Size = Vector3.new(0.2, 5, 0.5)
body.CFrame = CFrame.new(0, 20, 0) * CFrame.Angles(math.rad(30), math.rad(5), 0)
PH.trace(body, "body")
local ballast = PH.part({ Name = "ballast", ClassName = "CornerWedgePart", CanCollide = false, CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.5, 0, 50, 0) })
ballast.Size = Vector3.new(1, 1, 1)
ballast.CFrame = CFrame.new(2, 20.5, 0) * CFrame.Angles(math.rad(90), math.rad(5), math.rad(30))
do
	local c = Instance.new("WeldConstraint")
	c.Part0, c.Part1 = body, ballast
	c.Enabled = false
	c.Parent = body
	PH.at(7, function() c.Enabled = true end)
end
PH.at(8, function() body.AssemblyLinearVelocity = Vector3.new(25.5, -3.2, 8.5) end)
PH.run()
