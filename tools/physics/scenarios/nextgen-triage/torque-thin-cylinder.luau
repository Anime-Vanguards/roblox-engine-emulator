-- physics: frames=1 context=client tags=triage,torque
-- Studio: a Torque of (2, 0, -10) on a 1x0.2x0.2 cylinder spins it to w (222.391, -144.359, -162.591) in the first frame.
workspace.Gravity = 0
local body = PH.part({ Name = "body", Shape = Enum.PartType.Cylinder })
body.Size = Vector3.new(1, 0.2, 0.2)
PH.trace(body, "body")
do
	local c = Instance.new("Torque")
	local first = Instance.new("Attachment", body)
	c.Attachment0 = first
	c.Torque = Vector3.new(2, 0, -10)
	c.Parent = body
end
PH.run()
