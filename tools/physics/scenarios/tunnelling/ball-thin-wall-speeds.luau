-- physics: frames=40 context=server tags=tunnelling,high-speed,thin-part,ball
-- Five 1-stud balls fly with no gravity at an anchored wall 0.2 studs thick, 30 studs ahead, at 100, 300, 600, 1200 and 2400 studs/s. At the top speed a ball moves 40 studs a frame, far more than the wall is thick: which balls bounce off, stop or pass through tells how the step catches a fast, thin crossing.
local V = Vector3.new
workspace.Gravity = 0
PH.part({ Name = "Wall", Size = V(0.2, 12, 60), CFrame = CFrame.new(30, 6, 0), Anchored = true })
for i, speed in { 100, 300, 600, 1200, 2400 } do
	local ball = PH.part({ Name = "Ball" .. speed, Shape = Enum.PartType.Ball, Size = V(1, 1, 1), CFrame = CFrame.new(0, 6, (i - 3) * 10) })
	ball.AssemblyLinearVelocity = V(speed, 0, 0)
	PH.trace(ball)
end
PH.run()
