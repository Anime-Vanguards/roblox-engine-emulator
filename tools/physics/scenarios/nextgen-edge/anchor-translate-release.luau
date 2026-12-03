-- physics: frames=32 context=server tags=edit,flight
-- Translate a newly anchored falling cube before releasing it again.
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
	body.CFrame = body.CFrame + Vector3.new(0, 2, 0)
end)

PH.at(16, function()
	body.Anchored = false
end)

PH.run()
