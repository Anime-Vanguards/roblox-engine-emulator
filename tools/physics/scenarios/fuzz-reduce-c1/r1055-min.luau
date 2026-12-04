-- physics: frames=12 context=server tags=fuzz,reduction,signed-zero
-- Reduction of fuzz seed 1055: an upright 0.2x5x5 block falls from rest under gravity 24, alone; checks the sign of its zero angular velocity.
workspace.Gravity = 24
local body = PH.part({ Name = "body" })
body.Size = Vector3.new(0.2, 5, 5)
body.CFrame = CFrame.new(0, 6, 0)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
PH.run()
