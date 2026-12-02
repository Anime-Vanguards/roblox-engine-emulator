-- physics: frames=78 context=server tags=drop,contact,truss studio-version=0.747
-- Drop a truss from low clearance onto a plate in its default orientation.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(90, 2, 90),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

local body = PH.part({
	Name = "Body",
	ClassName = "TrussPart",
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(0, 1.65, 0),
	Material = Enum.Material.Metal,
})

PH.trace(body)

PH.run(78)
