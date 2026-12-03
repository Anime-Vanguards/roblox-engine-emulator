-- physics: frames=32 context=server tags=edit,flight
-- Apply a fixed impulse to a lone Massless part before and after restoring its mass flag.
game:GetService("Players").CharacterAutoLoads = false

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 60, 0),
	CanCollide = false,
})

PH.trace(body)

PH.at(8, function()
	body.Massless = true
	body:ApplyImpulse(Vector3.new(12, 0, 0))
end)

PH.at(16, function()
	body.Massless = false
	body:ApplyImpulse(Vector3.new(12, 0, 0))
end)

PH.run()
