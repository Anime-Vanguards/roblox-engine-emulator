-- physics: frames=3 context=server tags=contact,mass
-- Strike a supported box with a box of 1,000 times its mass and trace the first contact response.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Support",
	Size = Vector3.new(40, 2, 24),
	Position = Vector3.new(0, -1, 0),
	Anchored = true,
})

local base = PH.part({
	Name = "Base",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 1, 0),
	CustomPhysicalProperties = PhysicalProperties.new(0.1, 0, 0, 100, 100),
})

local top = PH.part({
	Name = "Top",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 3.55, 0),
	CustomPhysicalProperties = PhysicalProperties.new(100, 0, 0, 100, 100),
})

PH.note("mass-ratio", top.AssemblyMass / base.AssemblyMass)

PH.trace(base)
PH.trace(top)

PH.at(1, function()
	top.AssemblyLinearVelocity = Vector3.new(0, -35, 0)
end)

PH.run()
