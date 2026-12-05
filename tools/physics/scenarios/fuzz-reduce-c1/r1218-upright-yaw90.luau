-- physics: frames=30 context=server tags=fuzz,reduction,flight studio-version=0.747
workspace.Gravity = 260
local body = PH.part({ Name = "body", ClassName = "WedgePart", CanCollide = false, Material = Enum.Material.Rubber, CustomPhysicalProperties = PhysicalProperties.new(5, 1.2, 0, 100, 0) })
body.Size = Vector3.new(0.5, 5, 5)
body.CFrame = CFrame.new(0, 16, 0) * CFrame.Angles(0, math.rad(90), 0)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
body.AssemblyLinearVelocity = Vector3.new(0, 0.5, 0.5)
body.AssemblyAngularVelocity = Vector3.new(12, 0, 0)
PH.run()
