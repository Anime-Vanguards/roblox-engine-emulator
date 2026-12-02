-- physics: frames=130 context=server tags=drop,contact,ball studio-version=0.747
-- Drop a 9-stud ball beside the edge of a plate and trace the glancing contact.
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
	Size = Vector3.new(9, 9, 9),
	CFrame = CFrame.new(46.44, 62.794, 0) * CFrame.Angles(0, 0, math.rad(37)),
	Material = Enum.Material.Metal,
})

PH.trace(body)

PH.run(130)
