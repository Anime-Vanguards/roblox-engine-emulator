-- physics: frames=78 context=server tags=drop,contact,cylinder studio-version=0.747
-- Drop a tilted cylinder from low clearance and trace its first rim contact and rotation.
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
	Size = Vector3.new(2.8, 3.5, 3.5),
	CFrame = CFrame.new(0, 3.493, 0) * CFrame.Angles(0, 0, math.rad(37)),
	Material = Enum.Material.Wood,
})

PH.trace(body)

PH.run(78)
