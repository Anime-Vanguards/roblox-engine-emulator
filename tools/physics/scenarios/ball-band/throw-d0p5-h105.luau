-- physics: frames=60 context=server tags=ball-band,flight,ball
-- Diameter 0.5 ball thrown horizontally at 1.05 x cut (34.65 studs/s) under gravity 96. Swept-box rule promotes when vy ~ 0.19 cut for 0.95; a plain speed cut at vy ~ 0.31 cut.
workspace.Gravity = 96
local body = PH.part({ Name = "body", Shape = Enum.PartType.Ball })
body.Size = Vector3.new(0.5, 0.5, 0.5)
body.CFrame = CFrame.new(0, 2000, 0)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
body.AssemblyLinearVelocity = Vector3.new(34.65, 0, 0)
PH.run()
