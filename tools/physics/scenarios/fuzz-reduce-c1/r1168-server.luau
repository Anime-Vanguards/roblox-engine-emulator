-- physics: frames=12 context=server tags=fuzz,reduction,bodygyro studio-version=0.747
workspace.Gravity = 12
local body = PH.part({ Name = "body", ClassName = "TrussPart", CanCollide = false, Material = Enum.Material.Glass, CustomPhysicalProperties = PhysicalProperties.new(0.7, 1.2, 0.25, 100, 1) })
body.Size = Vector3.new(2, 2, 2)
body.CFrame = CFrame.new(0, 12, 0) * CFrame.Angles(0, math.rad(-45), math.rad(-15))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
do
	local c = Instance.new("BodyGyro")
	c.CFrame = CFrame.Angles(math.rad(80), math.rad(5), 0)
	c.P = 32
	c.D = 1
	c.MaxTorque = Vector3.new(256, 256, 16)
	c.Parent = body
end
PH.run()
