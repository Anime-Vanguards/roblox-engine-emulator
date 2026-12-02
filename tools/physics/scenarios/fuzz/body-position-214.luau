-- physics: frames=1 context=client tags=fuzz,bodyposition studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body" })
body.Size = Vector3.new(1, 1, 1)
PH.trace(body, "body")
do
	local c = Instance.new("BodyPosition")
	c.Position = Vector3.new(-3, 0, 8)
	c.Parent = body
end
PH.run()
