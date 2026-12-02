-- physics: frames=1 context=server tags=fuzz,planeconstraint studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body" })
body.Size = Vector3.new(1, 1, 1)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(1, 0, 0)
do
	local c = Instance.new("PlaneConstraint")
	local first = Instance.new("Attachment", body)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.Parent = body
end
PH.run()
