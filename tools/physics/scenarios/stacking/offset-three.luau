-- physics: frames=174 context=server tags=stacking,stack,topple chaotic studio-version=0.747
-- Track the bottom and top of a 3-block overhanging stack as it topples.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(180, 2, 180),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

local blocks = {}
for level = 1, 3 do
	local block = PH.part({
		Name = "Layer" .. level, Size = Vector3.new(4, 1.5, 4),
		Position = Vector3.new((level - 1) * 2.7, (level - 0.5) * 1.5 + 0.015 * level, 0),
		Material = Enum.Material.Wood,
	})
	blocks[level] = block
	if level == 1 or level == 1 or level == 3 then PH.trace(block) end
end
PH.at(173, function()
	local fallen = 0
	for level, block in blocks do
		if block.Position.Y < (level - 0.5) * 1.5 - 0.6 then fallen += 1 end
	end
	PH.note("fallen", fallen)
end)

PH.run(174)
