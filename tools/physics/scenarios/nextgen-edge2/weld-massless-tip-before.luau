-- physics: frames=22 context=server tags=weld,mass,impulse
-- Toggle the welded tip’s Massless flag before an offset impulse with root priority -10.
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
	RootPriority = 0,
})

local weld = Instance.new("WeldConstraint")
weld.Part0 = body
weld.Part1 = tip
weld.Parent = body

PH.trace(body)

PH.trace(tip)

PH.at(8, function()
	tip.Massless = true
	tip:ApplyImpulseAtPosition(Vector3.new(0, 5, 0), tip.Position)
	PH.note("root", tip.AssemblyRootPart.Name)
	PH.note("mass", body.AssemblyMass)
end)

PH.run()
