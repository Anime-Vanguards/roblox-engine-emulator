-- physics: frames=30 context=server tags=impulse,role
-- Apply equal and opposite impulses one frame apart and measure residual displacement.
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
	body:ApplyImpulse(Vector3.new(12, 0, 0))
end)

PH.at(13, function()
	body:ApplyImpulse(Vector3.new(-12, 0, 0))
end)

PH.run()
