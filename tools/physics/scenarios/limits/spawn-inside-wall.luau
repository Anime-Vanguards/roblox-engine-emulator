-- physics: frames=70 context=server tags=limits,spawn,depenetration studio-version=0.747
-- Spawn a box inside an anchored wall after the simulation has started and trace its escape.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

local wall = PH.part({
	Name = "Wall",
	Size = Vector3.new(4, 16, 16),
	CFrame = CFrame.new(0, 8, 0),
	Anchored = true,
})

PH.trace(wall)

PH.at(14, function()
	local body = PH.part({
		Name = "Body",
		Size = Vector3.new(2, 2, 2),
		CFrame = CFrame.new(1.65, 7, 0),
	})

	PH.trace(body)
end)

PH.run(70)
