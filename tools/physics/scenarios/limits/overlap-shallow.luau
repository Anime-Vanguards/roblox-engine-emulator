-- physics: frames=52 context=server tags=limits,depenetration studio-version=0.747
-- Start two free cubes 0.06 studs inside one another in zero gravity and trace separation.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

local first = PH.part({
	Name = "First",
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(-0.97, 4, 0),
})

local second = PH.part({
	Name = "Second",
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(0.97, 4, 0),
})

PH.trace(first)
PH.trace(second)

PH.run(52)
