-- physics: frames=90 context=server tags=drop,scale,edge,ball studio-version=0.747
-- Drop four 0.2-stud balls at different distances from a plate edge and record which ones hit the lip.
game:GetService("Players").CharacterAutoLoads = false

for i, offset in { -0.08, -0.025, 0.026, 0.075 } do
	local z = i * 12
	local floor = PH.part({
		Name = "Floor" .. i, Size = Vector3.new(12, 2, 8),
		Position = Vector3.new(0, -1, z), Anchored = true,
	})
	local ball = PH.part({
		Name = "Ball" .. i, Shape = Enum.PartType.Ball, Size = Vector3.new(0.2, 0.2, 0.2),
		Position = Vector3.new(6 + offset, 55.1, z),
	})
	PH.trace(ball)
	PH.watch(ball.Touched, "contact-" .. i, function(other) return other == floor end)
end

PH.run(90)
