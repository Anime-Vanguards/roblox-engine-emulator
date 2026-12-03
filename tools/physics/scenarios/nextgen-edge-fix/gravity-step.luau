-- physics: frames=3 context=client tags=gravity,edit
-- Measure the first two acceleration intervals after reducing gravity on a falling cube.

workspace.Gravity = 120

local body = PH.part({
	Name = "Box",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 35, 0),
	CanCollide = false,
})

PH.trace(body)

PH.at(2, function()
	workspace.Gravity = 30
end)

PH.run()
