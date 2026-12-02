-- physics: frames=1 context=server tags=fuzz,ramp studio-version=0.747
workspace.Gravity = 18
local floor = PH.part({ Name = "floor", Anchored = true })
floor.Size = Vector3.new(2, 1, 1)
floor.CFrame = CFrame.new(0, -0.5, 0)
local body = PH.part({ Name = "body" })
body.Size = Vector3.new(1, 1, 1)
body.CFrame = CFrame.new(0, 0.45, 0)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
PH.run()
