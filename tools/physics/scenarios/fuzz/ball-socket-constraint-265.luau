-- physics: frames=1 context=client tags=fuzz,ballsocketconstraint studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body" })
body.Size = Vector3.new(1, 1, 1)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot" })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(2, 0, 0)
do
	local c = Instance.new("BallSocketConstraint")
	local first = Instance.new("Attachment", body)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.Parent = body
end
PH.run()
