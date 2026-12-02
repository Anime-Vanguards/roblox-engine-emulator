-- physics: frames=130 context=server tags=drop,contact,block studio-version=0.747
-- Drop a block from 55 studs onto a plate with its corner facing down.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(90, 2, 90),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(28, 28, 28),
	CFrame = CFrame.new(0, 79.249, 0) * CFrame.Angles(math.rad(32), math.rad(19), math.rad(41)),
	Material = Enum.Material.Metal,
})

PH.trace(body)

PH.run(130)
