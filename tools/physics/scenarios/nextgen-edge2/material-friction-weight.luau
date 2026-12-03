-- physics: frames=45 context=client tags=client,material,contact
-- Change the friction weight of a client-local cube while sliding on its support.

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
	Position = Vector3.new(0, 1, 0),
	CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 100, 100),
})

PH.trace(body)

PH.at(4, function()
	body:ApplyImpulse(Vector3.xAxis * 10 * body.AssemblyMass)
end)

PH.at(11, function()
	body.CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 0, 1)
end)

PH.run()
