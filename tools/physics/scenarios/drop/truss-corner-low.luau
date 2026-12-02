-- physics: frames=78 context=server tags=drop,contact,truss studio-version=0.747
-- Drop a truss from low clearance onto a plate with its corner facing down.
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
	Size = Vector3.new(2, 3.5, 2),
	CFrame = CFrame.new(0, 2.9, 0) * CFrame.Angles(math.rad(32), math.rad(19), math.rad(41)),
	Material = Enum.Material.Concrete,
})

PH.trace(body)

PH.run(78)
