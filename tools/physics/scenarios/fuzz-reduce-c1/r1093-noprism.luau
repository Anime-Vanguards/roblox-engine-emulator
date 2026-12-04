-- physics: frames=12 context=client tags=fuzz,reduction,prismaticconstraint studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body", Shape = Enum.PartType.Cylinder, CanCollide = false, Material = Enum.Material.Rubber, CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.5, 1, 50, 100) })
body.Size = Vector3.new(3, 1, 1)
body.CFrame = CFrame.new(0, 12, 0) * CFrame.Angles(0, math.rad(-45), math.rad(90))
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false, Material = Enum.Material.Rubber })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(4, 12, 0) * CFrame.Angles(math.rad(30), math.rad(-15), math.rad(30))
body.AssemblyAngularVelocity = Vector3.new(-8, 4, 0.5)
PH.run()
