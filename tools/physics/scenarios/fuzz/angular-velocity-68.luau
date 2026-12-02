-- physics: frames=1 context=server tags=fuzz,angularvelocity studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body" })
body.Size = Vector3.new(1, 1, 1)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
do
	local c = Instance.new("AngularVelocity")
	local first = Instance.new("Attachment", body)
	c.Attachment0 = first
	c.AngularVelocity = Vector3.new(0, 0, 1)
	c.MaxTorque = 4
	c.Parent = body
end
PH.run()
