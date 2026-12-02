-- physics: frames=130 context=server tags=drop,contact,cornerwedge studio-version=0.747
-- Drop a cornerwedge from 55 studs onto a plate with its edge facing down.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(90, 2, 90),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

local body = PH.part({
	Name = "Body",
	ClassName = "CornerWedgePart",
	Size = Vector3.new(7.2, 9, 11.25),
	CFrame = CFrame.new(0, 63.053, 0) * CFrame.Angles(0, 0, math.rad(37)),
	Material = Enum.Material.Metal,
})

PH.trace(body)

PH.run(130)
