-- physics: frames=1 context=server tags=fuzz,rocketpropulsion studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body" })
body.Size = Vector3.new(1, 1, 1)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot" })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(1, 0, 0)
pivot:SetNetworkOwner(nil)
do
	local c = Instance.new("RocketPropulsion")
	c.Target = pivot
	c.Parent = body
	c:Fire()
end
PH.run()
