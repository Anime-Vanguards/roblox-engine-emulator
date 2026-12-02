-- physics: frames=130 context=server tags=drop,contact,cornerwedge studio-version=0.747
-- Drop a cornerwedge from 55 studs onto a plate in its default orientation.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(500, 2, 500),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

local body = PH.part({
	Name = "Body",
	ClassName = "CornerWedgePart",
	Size = Vector3.new(160, 200, 200),
	CFrame = CFrame.new(0, 155, 0),
	Material = Enum.Material.Concrete,
})

PH.trace(body)

PH.run(130)
