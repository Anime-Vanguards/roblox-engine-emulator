-- physics: frames=1 context=client tags=triage,bodythrust
-- Studio: a BodyThrust of (0, 0, 1) applied 0.9 stud off-centre on a 0.2x1x0.2 part spins it at w_y -100.408 in the first frame.
workspace.Gravity = 0
local body = PH.part({ Name = "body" })
body.Size = Vector3.new(0.2, 1, 0.2)
PH.trace(body, "body")
do
	local c = Instance.new("BodyThrust")
	c.Force = Vector3.new(0, 0, 1)
	c.Location = Vector3.new(0.9, 0, 0)
	c.Parent = body
end
PH.run()
