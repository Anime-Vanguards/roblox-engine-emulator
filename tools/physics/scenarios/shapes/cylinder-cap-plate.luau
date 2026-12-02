-- physics: frames=100 context=server tags=shapes,cylinder,manifold studio-version=0.747
-- Drop a long cylinder onto its cap and trace the angular response at the first contact.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(100, 2, 100),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

local roller = PH.part({
	Name = "Roller",
	Shape = Enum.PartType.Cylinder,
	Size = Vector3.new(7, 3, 3),
	CFrame = CFrame.new(0, 14, 0) * CFrame.Angles(0, 0, math.rad(90)),
})

PH.trace(roller)

PH.run(100)
