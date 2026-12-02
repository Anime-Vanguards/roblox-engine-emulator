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
	Size = Vector3.new(22.4, 28, 28),
	CFrame = CFrame.new(0, 77.747, 0) * CFrame.Angles(math.rad(32), math.rad(19), math.rad(41)),
	Material = Enum.Material.Concrete,
})

PH.trace(body)

PH.run(130)
