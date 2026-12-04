-- physics: frames=40 context=server tags=ball-band,flight,ball
-- Diameter 4 ball falling from 114 studs/s down; crosses the vertical cut 138 near f15.
workspace.Gravity = 96
local body = PH.part({ Name = "body", Shape = Enum.PartType.Ball })
body.Size = Vector3.new(4, 4, 4)
body.CFrame = CFrame.new(0, 2000, 0)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
body.AssemblyLinearVelocity = Vector3.new(0, -114, 0)
PH.run()
