-- physics: frames=42 context=server tags=fuzz,reduction,rocketpropulsion studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body", ClassName = "TrussPart", CanCollide = false })
body.Size = Vector3.new(2, 2, 2)
body.CFrame = CFrame.new(0, 12, 0) * CFrame.Angles(0, math.rad(-15), math.rad(30))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false, Material = Enum.Material.Concrete, CustomPhysicalProperties = PhysicalProperties.new(1, 1.2, 0.8, 100, 0) })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(4, 13, 0) * CFrame.Angles(math.rad(-15), 0, math.rad(-15))
do
	local c = Instance.new("RocketPropulsion")
	c.Target = pivot
	c.MaxThrust = 16
	c.MaxSpeed = 12
	c.TargetRadius = 0.25
	c.CartoonFactor = 0.7
	c.MaxTorque = Vector3.new(0, 0, 0)
	c.ThrustP = 1
	c.ThrustD = 0.001
	c.Parent = body
	c:Fire()
end
PH.run()
