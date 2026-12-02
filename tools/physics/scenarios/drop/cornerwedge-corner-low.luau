-- physics: frames=78 context=server tags=drop,contact,cornerwedge studio-version=0.747
-- Drop a cornerwedge from low clearance onto a plate with its corner facing down.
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
	Size = Vector3.new(2.8, 3.5, 4.375),
	CFrame = CFrame.new(0, 3.782, 0) * CFrame.Angles(math.rad(32), math.rad(19), math.rad(41)),
	Material = Enum.Material.Wood,
})

PH.trace(body)

PH.run(78)
