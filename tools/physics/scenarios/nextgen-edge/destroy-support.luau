-- physics: frames=90 context=server tags=contact,edit
-- Destroy the supporting floor while a sleeping box rests on it.
game:GetService("Players").CharacterAutoLoads = false

local support = PH.part({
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
	support:Destroy()
end)

PH.run()
