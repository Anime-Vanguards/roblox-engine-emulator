-- physics: frames=92 context=server tags=sleep,impulse
-- Measure the response of a settled cube to opposed angular impulses one callback apart.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Support",
	Size = Vector3.new(40, 2, 24),
	Position = Vector3.new(0, -1, 0),
	Anchored = true,
})

local body = PH.part({
	Name = "Box",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 1, 0),
})

PH.trace(body)

PH.at(72, function()
	body:ApplyAngularImpulse(Vector3.new(0, 0, 0.1))
end)

PH.at(73, function()
	body:ApplyAngularImpulse(Vector3.new(0, 0, -0.1))
end)

PH.run()
