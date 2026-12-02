-- physics: frames=1 context=client tags=fuzz,torque studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body" })
body.Size = Vector3.new(1, 1, 1)
PH.trace(body, "body")
do
	local c = Instance.new("Torque")
	local first = Instance.new("Attachment", body)
	c.Attachment0 = first
	c.Torque = Vector3.new(0, 6, 0)
	c.Parent = body
end
PH.run()
