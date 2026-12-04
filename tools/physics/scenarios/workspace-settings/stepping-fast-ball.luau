-- physics: frames=90 context=server tags=stepping,ccd,thin,impact,workspace-settings
-- Small balls at 150, 300 and 600 studs/s fly at a 0.2-stud anchored wall under normal gravity (so the birth witness can place the takes); capture with --stepping Fixed and Adaptive to see which pass through.
local V = Vector3.new

PH.part({ Name = "Wall", Size = V(0.2, 20, 40), Position = V(10, 10, 0), Anchored = true })
local balls = {}
for i, speed in { 150, 300, 600 } do
	local ball = PH.part({ Name = "Ball" .. i, Shape = Enum.PartType.Ball, Size = V(0.5, 0.5, 0.5), Position = V(-10, 10, -10 + 10 * (i - 1)) })
	ball.AssemblyLinearVelocity = V(speed, 0, 0)
	balls[i] = ball
	PH.trace(ball)
end
PH.at(89, function()
	for i = 1, 3 do PH.note("passed-" .. i, balls[i].Position.X > 10 and 1 or 0) end
end)

PH.run()
