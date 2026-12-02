-- physics: frames=78 context=server tags=filters,constraint,pair-filter studio-version=0.747
-- Exclude a floor for one falling box while the same floor catches a neighbouring box.
game:GetService("Players").CharacterAutoLoads = false

local floor = PH.part({
	Name = "Floor",
	Size = Vector3.new(44, 2, 30),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

local skip = PH.part({
	Name = "Skip",
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(-5, 8, 0),
})

local land = PH.part({
	Name = "Land",
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(5, 8, 0),
})

local exception = Instance.new("NoCollisionConstraint")
exception.Part0 = skip
exception.Part1 = floor
exception.Parent = skip

PH.trace(skip)
PH.trace(land)

PH.run(78)
