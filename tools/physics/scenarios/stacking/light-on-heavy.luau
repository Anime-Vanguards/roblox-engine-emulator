-- physics: frames=175 context=server tags=stacking,mass-ratio,stack studio-version=0.747
-- Drop a block of density 0.1 on an equal-volume block of density 100.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(100, 2, 100),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

local base = PH.part({
	Name = "Base",
	Size = Vector3.new(4, 3, 4),
	CFrame = CFrame.new(0, 1.5, 0),
	CustomPhysicalProperties = PhysicalProperties.new(100, 0.55, 0, 1, 1),
})

local top = PH.part({
	Name = "Top",
	Size = Vector3.new(4, 3, 4),
	CFrame = CFrame.new(0.05, 7, 0),
	CustomPhysicalProperties = PhysicalProperties.new(0.1, 0.55, 0, 1, 1),
})

PH.trace(base)
PH.trace(top)

PH.note("top-base-mass-ratio", top.AssemblyMass / base.AssemblyMass)

PH.run(175)
