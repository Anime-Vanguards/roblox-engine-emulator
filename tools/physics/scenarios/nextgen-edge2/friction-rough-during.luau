-- physics: frames=45 context=server tags=material,contact
-- Slide a falling cube onto a floor and change friction on PH18.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Support",
	Size = Vector3.new(40, 2, 24),
	Position = Vector3.new(0, -1, 0),
	Anchored = true,
	CustomPhysicalProperties = PhysicalProperties.new(1, 1, 0, 100, 100),
})

local body = PH.part({
	Name = "Box",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 4, 0),
	CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 100, 100),
})

PH.trace(body)

PH.at(2, function()
	body.AssemblyLinearVelocity = Vector3.new(12, 0, 0)
end)

PH.at(18, function()
	body.CustomPhysicalProperties = PhysicalProperties.new(1, 1, 0, 100, 100)
end)

PH.run()
