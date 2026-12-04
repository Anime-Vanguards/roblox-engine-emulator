-- physics: frames=12 context=server tags=fuzz,reduction,ramp studio-version=0.747
workspace.Gravity = 24
local body = PH.part({ Name = "body", ClassName = "CornerWedgePart", Material = Enum.Material.SmoothPlastic, CustomPhysicalProperties = PhysicalProperties.new(0.1, 0.125, 1, 1, 0) })
body.Size = Vector3.new(0.2, 5, 5)
body.CFrame = CFrame.new(0, 6, 0) * CFrame.Angles(math.rad(90), math.rad(30), math.rad(90))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
body.AssemblyLinearVelocity = Vector3.new(0, 12, -8)
PH.run()
