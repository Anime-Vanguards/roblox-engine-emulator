-- physics: frames=30 context=server tags=fuzz,reduction,composite,bodygyro,contact,weldconstraint studio-version=0.747
workspace.Gravity = 196.2
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.SmoothPlastic })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0) * CFrame.Angles(0, 0, math.rad(15))
local body = PH.part({ Name = "body", Material = Enum.Material.Glass })
body.Size = Vector3.new(1, 5, 0.5)
body.CFrame = CFrame.new(0, 1, 0) * CFrame.Angles(math.rad(30), math.rad(90), math.rad(-15))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local ballast = PH.part({ Name = "ballast", Shape = Enum.PartType.Ball, CanCollide = false, Material = Enum.Material.Glass })
ballast.Size = Vector3.new(1, 1, 1)
ballast.CFrame = CFrame.new(2, 1.5, 0) * CFrame.Angles(math.rad(-45), math.rad(90), 0)
ballast:SetNetworkOwner(nil)
do
	local c = Instance.new("WeldConstraint")
	c.Part0, c.Part1 = body, ballast
	c.Parent = body
end
body.AssemblyLinearVelocity = Vector3.new(-2, -8, 0)
PH.run()
