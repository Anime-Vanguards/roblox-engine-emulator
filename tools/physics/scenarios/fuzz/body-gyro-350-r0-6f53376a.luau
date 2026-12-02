-- physics: frames=1 context=client tags=fuzz,bodygyro studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body" })
body.Size = Vector3.new(1, 1, 1)
PH.trace(body, "body")
do
	local c = Instance.new("BodyGyro")
	c.CFrame = CFrame.Angles(math.rad(1), 0, 0)
	c.D = 0
	c.Parent = body
end
PH.run()
