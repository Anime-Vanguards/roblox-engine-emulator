-- physics: frames=78 context=server tags=drop,contact,wedge studio-version=0.747
-- Drop a wedge from low clearance onto a plate in its default orientation.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(90, 2, 90),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

local body = PH.part({
	Name = "Body",
	ClassName = "WedgePart",
	Size = Vector3.new(0.2, 0.2, 0.25),
	CFrame = CFrame.new(0, 0.75, 0),
	Material = Enum.Material.Wood,
})

PH.trace(body)

PH.run(78)
