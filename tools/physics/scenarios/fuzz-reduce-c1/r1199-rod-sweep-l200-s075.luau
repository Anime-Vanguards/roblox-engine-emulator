-- physics: frames=6 context=server tags=fuzz,reduction,spin,sweep
-- FLOAT-O birth-frame sweep of the lone r1199 rod: a 2x200x2 TrussPart (gravity 24, same CFrame and velocity) spinning at (0.5, 0.5, -2) x 0.75 = (0.375, 0.375, -1.5) rad/s from birth.
workspace.Gravity = 24
local body = PH.part({ Name = "body", ClassName = "TrussPart", Material = Enum.Material.Ice, CustomPhysicalProperties = PhysicalProperties.new(1, 1.2, 0.8, 100, 0) })
body.Size = Vector3.new(2, 200, 2)
body.CFrame = CFrame.new(0, 2, 0) * CFrame.Angles(math.rad(-15), math.rad(30), math.rad(-45))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
body.AssemblyLinearVelocity = Vector3.new(4, 0.5, -2)
body.AssemblyAngularVelocity = Vector3.new(0.375, 0.375, -1.5)
PH.run()
