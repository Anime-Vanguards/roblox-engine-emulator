-- physics: frames=130 context=server tags=drop,contact,block studio-version=0.747
-- Drop a block from 55 studs onto a plate with its edge facing down.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(90, 2, 90),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(9, 9, 9),
	CFrame = CFrame.new(0, 62.794, 0) * CFrame.Angles(0, 0, math.rad(37)),
	Material = Enum.Material.Concrete,
})

PH.trace(body)

PH.run(130)
