-- physics: frames=12 context=server tags=fuzz,reduction,explosion studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body", Shape = Enum.PartType.Ball, CanCollide = false, Material = Enum.Material.Rubber })
body.Size = Vector3.new(0.5, 0.5, 0.5)
body.CFrame = CFrame.new(0, 12, 0) * CFrame.Angles(math.rad(5), math.rad(30), math.rad(-45))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
body.AssemblyAngularVelocity = Vector3.new(0, -2, -2)
PH.run()
