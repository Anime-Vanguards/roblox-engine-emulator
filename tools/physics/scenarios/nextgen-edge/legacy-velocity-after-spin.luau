-- physics: frames=32 context=server tags=edit,flight
-- Write the legacy Velocity property immediately after setting angular velocity.
game:GetService("Players").CharacterAutoLoads = false

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 60, 0),
	CanCollide = false,
})

PH.trace(body)

PH.at(8, function()
	body.AssemblyAngularVelocity = Vector3.new(1, 0, 2)
	body.Velocity = Vector3.new(0, 8, 0)
end)

PH.run()
