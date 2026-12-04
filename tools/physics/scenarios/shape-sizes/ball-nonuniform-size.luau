-- physics: frames=120 context=server tags=ball,size,shapes,drop
-- Balls with non-uniform Size (2 x 4 x 6 and 6 x 2 x 4) drop onto a plate beside a uniform 2-stud ball; the ball uses its smallest dimension.
local V = Vector3.new
PH.part({ Name = "Plate", Size = V(60, 2, 20), Position = V(0, -1, 0), Anchored = true })
for i, size in { V(2, 4, 6), V(6, 2, 4), V(2, 2, 2) } do
	local ball = PH.part({ Name = "Ball" .. i, Shape = Enum.PartType.Ball, Size = size, Position = V(-12 + 12 * (i - 1), 6, 0) })
	PH.trace(ball)
	PH.at(1, function() PH.note("size-" .. i, tostring(ball.Size)) end)
end

PH.run()
