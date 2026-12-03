-- physics: frames=36 context=client tags=gravity,edit
-- Measure two gravity writes in one callback on a moving client part.

workspace.Gravity = 0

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
	workspace.Gravity = 180
	workspace.Gravity = 0
end)

PH.run()
