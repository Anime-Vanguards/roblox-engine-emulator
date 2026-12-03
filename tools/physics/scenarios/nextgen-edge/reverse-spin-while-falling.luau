-- physics: frames=32 context=server tags=edit,flight
-- Reverse a rapid spin during free fall.
game:GetService("Players").CharacterAutoLoads = false

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 60, 0),
	CanCollide = false,
})

PH.trace(body)

PH.at(8, function()
	body.AssemblyAngularVelocity = Vector3.new(0, 0, 70)
end)

PH.at(16, function()
	body.AssemblyAngularVelocity = -body.AssemblyAngularVelocity
end)

PH.run()
