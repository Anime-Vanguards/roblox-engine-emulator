-- physics: frames=90 context=server tags=contact,edit
-- Embed a resting box partway into its support.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Anchored = true,
	Size = Vector3.new(48, 2, 48),
	Position = Vector3.new(0, -1, 0),
})

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 1, 0),
})

PH.trace(body)

PH.at(70, function()
	body.CFrame = body.CFrame - Vector3.new(0, 0.45, 0)
end)

PH.run()
