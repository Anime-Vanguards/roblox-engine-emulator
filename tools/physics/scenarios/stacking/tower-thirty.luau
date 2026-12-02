-- physics: frames=174 context=server tags=stacking,stack,rest chaotic studio-version=0.747
-- Measure loss of support in a narrow 30-block tower without an initial side push.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(180, 2, 180),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

local blocks = {}
for level = 1, 30 do
	local block = PH.part({
		Name = "Layer" .. level, Size = Vector3.new(6, 1, 6),
		Position = Vector3.new(0, (level - 0.5) * 1 + 0.015 * level, 0),
		Material = Enum.Material.Wood,
	})
	blocks[level] = block
	if level == 1 or level == 15 or level == 30 then PH.trace(block) end
end
PH.at(173, function()
	local fallen = 0
	for level = 2, #blocks do
		local lower, upper = blocks[level - 1], blocks[level]
		local center = lower.CFrame:PointToObjectSpace(upper.Position)
		if center.Y < lower.Size.Y / 2 or math.abs(center.X) > lower.Size.X / 2 or math.abs(center.Z) > lower.Size.Z / 2 then
			fallen += 1
		end
	end
	PH.note("fallen", fallen)
	PH.note("top-y", blocks[#blocks].Position.Y)
end)

PH.run(174)
