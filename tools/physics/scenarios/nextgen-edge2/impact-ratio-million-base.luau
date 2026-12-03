-- physics: frames=44 context=server tags=contact,mass
-- Drop the upper cube across a four-stud gap with upper-to-lower mass ratio 0.00000100.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Support",
	Size = Vector3.new(40, 2, 24),
	Position = Vector3.new(0, -1, 0),
	Anchored = true,
})

local base = PH.part({
	Name = "Base",
	Size = Vector3.new(10, 10, 10),
	Position = Vector3.new(0, 5, 0),
	CustomPhysicalProperties = PhysicalProperties.new(100, 0, 0, 100, 100),
})

local top = PH.part({
	Name = "Top",
	Size = Vector3.new(1, 1, 1),
	Position = Vector3.new(0, 14.5, 0),
	CustomPhysicalProperties = PhysicalProperties.new(0.1, 0, 0, 100, 100),
})

PH.note("mass-ratio", top.AssemblyMass / base.AssemblyMass)

PH.trace(base)
PH.trace(top)

PH.run()
