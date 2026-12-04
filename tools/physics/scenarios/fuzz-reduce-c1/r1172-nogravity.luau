-- physics: frames=12 context=server tags=fuzz,reduction,rocketpropulsion studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body", ClassName = "CornerWedgePart", CanCollide = false, Material = Enum.Material.Metal })
body.Size = Vector3.new(0.2, 0.2, 1)
body.CFrame = CFrame.new(0, 12, 0) * CFrame.Angles(math.rad(30), math.rad(30), math.rad(5))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false, Material = Enum.Material.Glass })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(4, 13, 0) * CFrame.Angles(math.rad(5), math.rad(90), math.rad(-45))
do
	local c = Instance.new("RocketPropulsion")
	c.Target = pivot
	c.MaxThrust = 16
	c.MaxSpeed = 1
	c.TargetRadius = 0.25
	c.CartoonFactor = 0.7
	c.MaxTorque = Vector3.new(0, 0, 0)
	c.ThrustP = 96
	c.ThrustD = 0.001
	c.Parent = body
	c:Fire()
end
PH.run()
