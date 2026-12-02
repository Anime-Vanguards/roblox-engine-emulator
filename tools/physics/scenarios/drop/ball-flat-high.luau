-- physics: frames=130 context=server tags=drop,contact,ball studio-version=0.747
-- Drop a 200-stud ball vertically onto the middle of a flat plate.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(500, 2, 500),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

local body = PH.part({
	Name = "Body",
	Shape = Enum.PartType.Ball,
	Size = Vector3.new(200, 200, 200),
	CFrame = CFrame.new(0, 155, 0),
	Material = Enum.Material.Concrete,
})

PH.trace(body)

PH.run(130)
