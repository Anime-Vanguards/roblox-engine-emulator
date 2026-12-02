-- physics: frames=1 context=server tags=fuzz,touch studio-version=0.747
workspace.Gravity = 0
local floor = PH.part({ Name = "floor" })
floor.Size = Vector3.new(1, 1, 1)
floor:SetNetworkOwner(nil)
local body = PH.part({ Name = "body" })
body.Size = Vector3.new(1, 1, 1)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
PH.watch(body.Touched, "touch")
PH.watch(body.TouchEnded, "end-touch")
PH.run()
