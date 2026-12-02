-- physics: frames=112 context=server tags=limits,density,impact studio-version=0.747
-- Drop a block of density 0.0001 and sample its actual mass and contact response.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(100, 2, 100),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(0, 12, 0),
	CustomPhysicalProperties = PhysicalProperties.new(0.0001, 0.3, 0.2, 1, 1),
})

PH.trace(body)

PH.note("density", body.CurrentPhysicalProperties.Density)
PH.note("mass", body.AssemblyMass)

PH.run(112)
