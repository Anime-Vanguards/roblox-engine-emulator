-- physics: frames=32 context=server tags=edit,flight
-- Increase the density between two equal world-space impulses.
game:GetService("Players").CharacterAutoLoads = false

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 60, 0),
	CanCollide = false,
})

PH.trace(body)

PH.at(8, function()
	body:ApplyImpulse(Vector3.new(12, 0, 0))
end)

PH.at(16, function()
	body.CustomPhysicalProperties = PhysicalProperties.new(8, 0, 0, 1, 1)
	body:ApplyImpulse(Vector3.new(12, 0, 0))
end)

PH.run()
