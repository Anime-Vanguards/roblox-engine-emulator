-- physics: frames=40 context=server tags=ball-band,flight,ball
-- Diameter 1 ball, rotated (0.3, 0.7, 0.2) rad, falling from 24 studs/s down; crosses the cut 48 near f15.
workspace.Gravity = 96
local body = PH.part({ Name = "body", Shape = Enum.PartType.Ball })
body.Size = Vector3.new(1, 1, 1)
body.CFrame = CFrame.new(0, 2000, 0) * CFrame.Angles(0.3, 0.7, 0.2)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
body.AssemblyLinearVelocity = Vector3.new(0, -24, 0)
PH.run()
