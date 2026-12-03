-- physics: frames=24 context=server tags=impulse,anchored
-- Apply the same angular impulse on eight successive frames to a anchored cube. Release it afterward to check for stored momentum.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 60, 0),
	CanCollide = false,
	Anchored = true,
})

PH.trace(body)

for frame = 5, 12 do
	PH.at(frame, function()
		body:ApplyAngularImpulse(Vector3.new(0, 0, 8))
	end)
end

PH.at(13, function()
	body.Anchored = false
end)

PH.run()
