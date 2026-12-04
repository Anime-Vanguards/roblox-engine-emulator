-- physics: frames=12 context=server tags=fuzz,reduction,touch studio-version=0.747
workspace.Gravity = 24
local body = PH.part({ Name = "body", Shape = Enum.PartType.Cylinder, CanCollide = false, Material = Enum.Material.Rubber, CustomPhysicalProperties = PhysicalProperties.new(1, 0.125, 0.25, 100, 0) })
body.Size = Vector3.new(16, 40, 40)
body.CFrame = CFrame.new(0, 4, 0) * CFrame.Angles(0, math.rad(-15), math.rad(-15))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
body.AssemblyLinearVelocity = Vector3.new(0, -30, 0)
PH.run()
