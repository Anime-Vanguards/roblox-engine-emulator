-- physics: frames=95 context=server tags=bounce,weights,custom-properties studio-version=0.747
-- Measure rebound speed with floor and body elasticity weights of 1 and 100.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(180, 2, 180),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
	CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0.1, 1, 1),
})

local body = PH.part({
	Name = "Body",
	Shape = Enum.PartType.Ball,
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(0, 15, 0),
	CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0.95, 1, 100),
})

PH.trace(body)

PH.run(95)
