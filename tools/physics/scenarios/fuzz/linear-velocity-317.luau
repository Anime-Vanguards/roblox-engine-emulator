-- physics: frames=1 context=server tags=fuzz,linearvelocity studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body" })
body.Size = Vector3.new(1, 1, 1)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
do
	local c = Instance.new("LinearVelocity")
	local first = Instance.new("Attachment", body)
	c.Attachment0 = first
	c.VectorVelocity = Vector3.new(0, 3, 0)
	c.Parent = body
end
PH.run()
