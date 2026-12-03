-- physics: frames=30 context=server tags=gravity,edit
-- Apply gravity for exactly one frame to a body that starts in zero gravity.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 60, 0),
	CanCollide = false,
})

PH.trace(body)

PH.at(12, function()
	workspace.Gravity = 120
end)

PH.at(13, function()
	workspace.Gravity = 0
end)

PH.run()
