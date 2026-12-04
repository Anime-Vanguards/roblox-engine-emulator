-- physics: frames=40 context=server tags=ball-band,flight,ball
-- Diameter 2 ball falling from 54 studs/s down; crosses the vertical cut 78 near f15.
workspace.Gravity = 96
local body = PH.part({ Name = "body", Shape = Enum.PartType.Ball })
body.Size = Vector3.new(2, 2, 2)
body.CFrame = CFrame.new(0, 2000, 0)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
body.AssemblyLinearVelocity = Vector3.new(0, -54, 0)
PH.run()
