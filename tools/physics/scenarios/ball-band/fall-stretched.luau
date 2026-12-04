-- physics: frames=40 context=server tags=ball-band,flight,ball
-- Ball with Size 1x3x1 falling from 24 studs/s down; the d=1 cut is 48 near f15, a d=3 cut 108 near f60.
workspace.Gravity = 96
local body = PH.part({ Name = "body", Shape = Enum.PartType.Ball })
body.Size = Vector3.new(1, 3, 1)
body.CFrame = CFrame.new(0, 2000, 0)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
body.AssemblyLinearVelocity = Vector3.new(0, -24, 0)
PH.run()
