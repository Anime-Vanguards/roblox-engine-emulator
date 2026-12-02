-- physics: frames=77 context=server tags=shapes,cornerwedge,narrowphase studio-version=0.747
-- Place a ball inside the corner wedge's bounding box, clear of its sloped faces, and trace first contact.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Slope",
	ClassName = "CornerWedgePart",
	Size = Vector3.new(16, 14, 16),
	CFrame = CFrame.new(0, 7, 0),
	Anchored = true,
})

local ball = PH.part({
	Name = "Ball",
	Shape = Enum.PartType.Ball,
	Size = Vector3.new(1, 1, 1),
	CFrame = CFrame.new(-5, 11, 5),
})

PH.trace(ball)

PH.run(77)
