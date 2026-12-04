-- physics: frames=42 context=server tags=fuzz,reduction,touch studio-version=0.747
workspace.Gravity = 24
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Metal })
floor.Size = Vector3.new(40, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0)
local body = PH.part({ Name = "body", CanCollide = false })
body.Size = Vector3.new(0.2, 0.5, 0.2)
body.CFrame = CFrame.new(0, 2, 0) * CFrame.Angles(0, math.rad(30), math.rad(-45))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
PH.watch(body.Touched, "touch")
PH.watch(body.TouchEnded, "end-touch")
local ballast = PH.part({ Name = "ballast", ClassName = "WedgePart", CanCollide = false, Material = Enum.Material.Rubber })
ballast.Size = Vector3.new(1, 1, 1)
ballast.CFrame = CFrame.new(2, 2.5, 0) * CFrame.Angles(0, math.rad(5), math.rad(-45))
ballast:SetNetworkOwner(nil)
do
	local c = Instance.new("WeldConstraint")
	c.Part0, c.Part1 = body, ballast
	c.Parent = body
end
do
	local c = Instance.new("BodyThrust")
	c.Force = Vector3.new(8, 0.5, 8)
	c.Location = Vector3.new(0.5, 0.9, 0.1)
	c.Parent = body
end
PH.run()
