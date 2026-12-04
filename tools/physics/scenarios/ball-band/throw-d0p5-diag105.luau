-- physics: frames=60 context=server tags=ball-band,flight,ball
-- Diameter 0.5 ball thrown 45 deg down in X-Y at |v| = 1.05 x cut. Swept-box product (1-vx/2cut)(1-vy/2cut) < 0.5 promotes on the diagonal from |v| = 0.828 cut; a plain speed cut from |v| = cut.
workspace.Gravity = 96
local body = PH.part({ Name = "body", Shape = Enum.PartType.Ball })
body.Size = Vector3.new(0.5, 0.5, 0.5)
body.CFrame = CFrame.new(0, 2000, 0)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
body.AssemblyLinearVelocity = Vector3.new(24.5012, -24.5012, 0)
PH.run()
