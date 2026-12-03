-- physics: frames=32 context=server tags=edit,flight
-- Change the inertia tensor by resizing a spinning, falling body.
game:GetService("Players").CharacterAutoLoads = false

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 60, 0),
	CanCollide = false,
})

PH.trace(body)

PH.at(8, function()
	body.AssemblyAngularVelocity = Vector3.new(3, 0, 1)
end)

PH.at(16, function()
	body.Size = Vector3.new(2, 8, 1)
end)

PH.run()
