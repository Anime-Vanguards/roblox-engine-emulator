-- physics: frames=78 context=server tags=drop,contact,ball studio-version=0.747
-- Drop a 3.5-stud ball beside the corner of a plate and trace the glancing contact.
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
	Size = Vector3.new(3.5, 3.5, 3.5),
	CFrame = CFrame.new(45.56, 3.681, 45.56) * CFrame.Angles(math.rad(32), math.rad(19), math.rad(41)),
	Material = Enum.Material.Wood,
})

PH.trace(body)

PH.run(78)
