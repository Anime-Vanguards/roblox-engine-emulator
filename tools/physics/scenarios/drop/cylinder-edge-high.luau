-- physics: frames=130 context=server tags=drop,contact,cylinder studio-version=0.747
-- Drop a tilted cylinder from 55 studs and trace its first rim contact and rotation.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(90, 2, 90),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

local body = PH.part({
	Name = "Body",
	Shape = Enum.PartType.Cylinder,
	Size = Vector3.new(7.2, 9, 9),
	CFrame = CFrame.new(0, 62.312, 0) * CFrame.Angles(0, 0, math.rad(37)),
	Material = Enum.Material.Wood,
})

PH.trace(body)

PH.run(130)
