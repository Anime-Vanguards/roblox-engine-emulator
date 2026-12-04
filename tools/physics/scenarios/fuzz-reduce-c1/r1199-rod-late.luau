-- physics: frames=30 context=server tags=fuzz,reduction,spin
-- The lone r1199 rod (2x200x2 TrussPart, gravity 24) born at rest; its velocity (4, 0.5, -2) and spin (0.5, 0.5, -2) are written by script at PH10, after birth, to separate the steady free-spin step from the birth frame.
workspace.Gravity = 24
local body = PH.part({ Name = "body", ClassName = "TrussPart", Material = Enum.Material.Ice, CustomPhysicalProperties = PhysicalProperties.new(1, 1.2, 0.8, 100, 0) })
body.Size = Vector3.new(2, 200, 2)
body.CFrame = CFrame.new(0, 2, 0) * CFrame.Angles(math.rad(-15), math.rad(30), math.rad(-45))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
PH.at(10, function()
	body.AssemblyLinearVelocity = Vector3.new(4, 0.5, -2)
	body.AssemblyAngularVelocity = Vector3.new(0.5, 0.5, -2)
end)
PH.run()
