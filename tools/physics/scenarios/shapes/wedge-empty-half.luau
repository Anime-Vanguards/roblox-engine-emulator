-- physics: frames=77 context=server tags=shapes,wedge,narrowphase studio-version=0.747
-- Place a ball in the empty half of a wedge's bounding box and trace the fall onto its sloped face.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Slope",
	ClassName = "WedgePart",
	Size = Vector3.new(14, 14, 20),
	CFrame = CFrame.new(0, 7, 0),
	Anchored = true,
})

local ball = PH.part({
	Name = "Ball",
	Shape = Enum.PartType.Ball,
	Size = Vector3.new(1, 1, 1),
	CFrame = CFrame.new(0, 11, -7),
})

PH.trace(ball)

PH.run(77)
