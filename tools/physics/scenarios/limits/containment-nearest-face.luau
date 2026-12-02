-- physics: frames=65 context=server tags=limits,depenetration,containment studio-version=0.747
-- Offset two enclosed cubes to opposite sides of a slab and trace which face each exits.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

PH.part({
	Name = "Slab",
	Size = Vector3.new(8, 32, 55),
	CFrame = CFrame.new(0, 12, 0),
	Anchored = true,
})

local left = PH.part({
	Name = "Left",
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(-0.15, 12, -7),
})

local right = PH.part({
	Name = "Right",
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(0.15, 12, 7),
})

PH.trace(left)
PH.trace(right)

PH.run(65)
