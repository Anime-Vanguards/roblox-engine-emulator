-- physics: frames=3 context=server tags=weld,mass,impulse
-- Measure the first step after applying an offset impulse to a welded tip and making it Massless in the same callback.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

local body = PH.part({
	Name = "Box",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 20, 0),
	CanCollide = false,
	RootPriority = -10,
})

local tip = PH.part({
	Name = "Tip",
	Size = Vector3.new(1, 1, 1),
	Position = Vector3.new(2, 20, 0),
	CanCollide = false,
})

local weld = Instance.new("WeldConstraint")
weld.Part0 = body
weld.Part1 = tip
weld.Parent = body

PH.trace(body)

PH.trace(tip)

PH.at(2, function()
	tip:ApplyImpulseAtPosition(Vector3.new(0, 5, 0), tip.Position)
	tip.Massless = true
end)

PH.run()
