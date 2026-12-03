-- physics: frames=1 context=client tags=fuzz,bodyvelocity studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body" })
body.Size = Vector3.new(0.2, 0.5, 1)
PH.trace(body, "body")
do
	local c = Instance.new("BodyThrust")
	c.Force = Vector3.new(0, -10, 0)
	c.Location = Vector3.new(1, 0, 0)
	c.Parent = body
end
PH.run()
