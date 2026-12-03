-- physics: frames=36 context=server tags=gravity,edit
-- Measure a four-frame low-gravity interval on a moving server part.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 120

local body = PH.part({
	Name = "Box",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 35, 0),
	CanCollide = false,
})

PH.trace(body)

PH.at(4, function()
	body.AssemblyLinearVelocity = Vector3.new(0, 3, 0)
end)

PH.at(12, function()
	workspace.Gravity = 30
end)

PH.at(16, function()
	workspace.Gravity = 120
end)

PH.run()
