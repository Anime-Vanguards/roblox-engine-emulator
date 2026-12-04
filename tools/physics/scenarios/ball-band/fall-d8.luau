-- physics: frames=40 context=server tags=ball-band,flight,ball
-- Diameter 8 ball falling from 234 studs/s down; crosses the vertical cut 258 near f15.
workspace.Gravity = 96
local body = PH.part({ Name = "body", Shape = Enum.PartType.Ball })
body.Size = Vector3.new(8, 8, 8)
body.CFrame = CFrame.new(0, 2000, 0)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
body.AssemblyLinearVelocity = Vector3.new(0, -234, 0)
PH.run()
