-- physics: frames=78 context=server tags=drop,contact,ball studio-version=0.747
-- Drop a 0.2-stud ball vertically onto the middle of a flat plate.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(90, 2, 90),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

local body = PH.part({
	Name = "Body",
	Shape = Enum.PartType.Ball,
	Size = Vector3.new(0.2, 0.2, 0.2),
	CFrame = CFrame.new(0, 0.75, 0),
	Material = Enum.Material.Concrete,
})

PH.trace(body)

PH.run(78)
