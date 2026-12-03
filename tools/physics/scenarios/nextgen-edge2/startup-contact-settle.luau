-- physics: frames=44 context=server tags=startup,solver,contact
-- Compare the first impact and resting height of two unequal cubes under each startup solver setting.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Support",
	Size = Vector3.new(40, 2, 24),
	Position = Vector3.new(0, -1, 0),
	Anchored = true,
})

local base = PH.part({
	Name = "Base",
	Size = Vector3.new(1, 1, 1),
	Position = Vector3.new(0, 0.5, 0),
	CustomPhysicalProperties = PhysicalProperties.new(0.05, 0, 0, 100, 100),
})

local top = PH.part({
	Name = "Top",
	Size = Vector3.new(3, 3, 3),
	Position = Vector3.new(0, 4, 0),
	CustomPhysicalProperties = PhysicalProperties.new(30, 0, 0, 100, 100),
})

PH.trace(base)
PH.trace(top)

PH.run()
