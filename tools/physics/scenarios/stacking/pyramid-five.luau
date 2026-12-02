-- physics: frames=165 context=server tags=stacking,pyramid,rest studio-version=0.747
-- Let five staggered rows settle and trace each row's outside block and the peak.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(100, 2, 100),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

for level = 1, 5 do
	for column = 1, 6 - level do
		local block = PH.part({
			Name = "Row" .. level .. "Block" .. column,
			Size = Vector3.new(4, 1.8, 3),
			Position = Vector3.new((column - (7 - level) / 2) * 4.05, (level - 0.5) * 1.81, 0),
			Material = Enum.Material.Brick,
		})
		if column == 1 or (level == 1 and column == 5) then PH.trace(block) end
	end
end

PH.run(165)
