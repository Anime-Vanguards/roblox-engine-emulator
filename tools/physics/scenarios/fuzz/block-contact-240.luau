-- physics: frames=1 context=server tags=fuzz,touch studio-version=0.747
workspace.Gravity = 0
local floor = PH.part({ Name = "floor" })
floor.Size = Vector3.new(1, 1, 1)
floor:SetNetworkOwner(nil)
local body = PH.part({ Name = "body" })
body.Size = Vector3.new(1, 1, 1)
body.CFrame = CFrame.new(0, 0.45, 0)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
body.AssemblyLinearVelocity = Vector3.new(0, -12, 0)
PH.run()
