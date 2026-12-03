-- physics: frames=99 context=server tags=impulse,resting
-- Apply the same angular impulse on eight successive frames to a resting cube.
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

for frame = 80, 87 do
	PH.at(frame, function()
		body:ApplyAngularImpulse(Vector3.new(0, 0, 8))
	end)
end

PH.run()
