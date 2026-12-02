-- physics: frames=1 context=client tags=fuzz,bodyvelocity studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body" })
body.Size = Vector3.new(1, 1, 1)
PH.trace(body, "body")
do
	local c = Instance.new("BodyVelocity")
	c.Velocity = Vector3.new(0, 0, -1)
	c.Parent = body
end
PH.run()
