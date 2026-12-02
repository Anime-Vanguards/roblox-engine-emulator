-- physics: frames=103 context=server tags=bounce,custom-properties,restitution studio-version=0.747
-- Drop a ball on a plate with custom elasticity 0.35 on both surfaces.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(90, 2, 90),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
	CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0.35, 1, 1),
})

local body = PH.part({
	Name = "Body",
	Shape = Enum.PartType.Ball,
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(0, 12, 0),
	CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0.35, 1, 1),
})

PH.trace(body)

PH.run(103)
