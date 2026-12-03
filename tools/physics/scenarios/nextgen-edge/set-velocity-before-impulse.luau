-- physics: frames=32 context=server tags=edit,flight
-- Write velocity and then apply an impulse in the same callback.
game:GetService("Players").CharacterAutoLoads = false

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 60, 0),
	CanCollide = false,
})

PH.trace(body)

PH.at(8, function()
	body.AssemblyLinearVelocity = Vector3.new(2, 0, 0)
	body:ApplyImpulse(Vector3.new(12, 0, 0))
end)

PH.run()
