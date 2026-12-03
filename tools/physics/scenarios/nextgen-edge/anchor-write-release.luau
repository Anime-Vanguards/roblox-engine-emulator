-- physics: frames=32 context=server tags=edit,flight
-- Write linear velocity to an anchored cube and measure its motion at release.
game:GetService("Players").CharacterAutoLoads = false

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 60, 0),
	CanCollide = false,
})

PH.trace(body)

PH.at(8, function()
	body.Anchored = true
	body.AssemblyLinearVelocity = Vector3.new(9, 0, 0)
end)

PH.at(16, function()
	body.Anchored = false
end)

PH.run()
