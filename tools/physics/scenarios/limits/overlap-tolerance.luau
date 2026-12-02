-- physics: frames=66 context=server tags=limits,depenetration,velocity studio-version=0.747
-- Compare three initial penetration depths in zero gravity and trace the displacement and reported velocity separately.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

PH.part({
	Name = "Floor",
	Size = Vector3.new(100, 2, 100),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

for i, depth in { 0.02, 0.08, 0.5 } do
	local ball = PH.part({
		Name = "Depth" .. i, Shape = Enum.PartType.Ball, Size = Vector3.new(4, 4, 4),
		Position = Vector3.new(i * 9, 2 - depth, 0),
	})
	PH.trace(ball)
	PH.at(60, function() PH.note("depth-" .. i, 2 - ball.Position.Y) end)
end

PH.run(66)
