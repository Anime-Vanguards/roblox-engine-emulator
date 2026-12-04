-- physics: frames=42 context=server tags=fuzz,reduction,nocollisionconstraint studio-version=0.747
workspace.Gravity = 96
local body = PH.part({ Name = "body", Shape = Enum.PartType.Ball })
body.Size = Vector3.new(1, 1, 1)
body.CFrame = CFrame.new(0, 4, 0) * CFrame.Angles(math.rad(-15), 0, 0)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
body.AssemblyLinearVelocity = Vector3.new(4, 0.5, 0)
PH.run()
