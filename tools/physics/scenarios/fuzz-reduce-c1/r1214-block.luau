-- physics: frames=18 context=client tags=fuzz,reduction,rocketpropulsion studio-version=0.747
workspace.Gravity = 12
local body = PH.part({ Name = "body", CanCollide = false, Material = Enum.Material.Rubber, CustomPhysicalProperties = PhysicalProperties.new(0.1, 0.5, 0.8, 50, 100) })
body.Size = Vector3.new(1, 0.5, 2)
body.CFrame = CFrame.new(0, 20, 0) * CFrame.Angles(math.rad(30), math.rad(30), 0)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", CanCollide = false, Material = Enum.Material.Rubber })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(2, 21, 0) * CFrame.Angles(math.rad(90), math.rad(-45), math.rad(-15))
do
	local c = Instance.new("RocketPropulsion")
	c.Target = pivot
	c.MaxThrust = 256
	c.MaxSpeed = 4
	c.TargetRadius = 0.25
	c.CartoonFactor = 0.7
	c.MaxTorque = Vector3.new(0, 0, 0)
	c.ThrustP = 1
	c.ThrustD = 0.001
	c.Parent = body
	c:Fire()
end
do
	local c = Instance.new("Torque")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0.5, 0.5, -0.5)
	first.Orientation = Vector3.new(0, 0, 5)
	c.Attachment0 = first
	c.Torque = Vector3.new(2, 24, -12)
	c.RelativeTo = Enum.ActuatorRelativeTo.World
	c.Parent = body
end
body.AssemblyAngularVelocity = Vector3.new(0, 12, 4)
PH.run()
