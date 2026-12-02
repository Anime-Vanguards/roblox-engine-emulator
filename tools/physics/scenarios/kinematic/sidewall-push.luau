-- physics: frames=132 context=server tags=kinematic,cframe,platform studio-version=0.747
-- Move a side wall across a fixed floor by CFrame and trace the displaced box.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(110, 2, 110),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

local wall = PH.part({
	Name = "Wall",
	Size = Vector3.new(2, 8, 10),
	CFrame = CFrame.new(-5, 4, 0),
	Anchored = true,
})

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(0, 1, 0),
})

PH.trace(wall)
PH.trace(body)

for frame = 30, 104 do
	PH.at(frame, function() wall.CFrame += Vector3.new(0.18, 0, 0) end)
end

PH.run(132)
