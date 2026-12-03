-- physics: frames=24 context=server tags=impulse,free
-- Apply the same linear impulse on eight successive frames to a free cube.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 60, 0),
	CanCollide = false,
})

PH.trace(body)

for frame = 5, 12 do
	PH.at(frame, function()
		body:ApplyImpulse(Vector3.new(12, 0, 0))
	end)
end

PH.run()
