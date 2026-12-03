-- physics: frames=110 context=server tags=cutscene,debris,chaotic
-- A hanging canopy comes apart in three scripted cues above a stepped set.

local V = Vector3.new

local function block(name, x, y, z, size, anchored)
	return PH.part({
		Name = name, Position = V(x, y, z), Size = size,
		Anchored = anchored or false,
	})
end

local function floor()
	return block("Floor", 0, -0.5, 0, V(140, 1, 100), true)
end

local function weld(first, second)
	local link = Instance.new("WeldConstraint")
	link.Part0 = first
	link.Part1 = second
	link.Parent = first
	return link
end

floor()
for i = 1, 4 do
	block("Step", i * 2 - 5, i * 0.4, 0, V(2, i * 0.8, 10), true)
end
for row = 1, 3 do
	local rail = block("Rail", 0, 10 + row * 0.5, (row - 2) * 1.6, V(11, 0.4, 0.4), true)
	rail.CanCollide = false
	local ties = {}
	for i = 1, 7 do
		local piece = block("Panel", (i - 4) * 1.4, rail.Position.Y - 0.4, rail.Position.Z, V(1.37, 0.7, 1.55))
		table.insert(ties, weld(rail, piece))
		if i == 3 or i == 6 then PH.trace(piece, "Panel" .. row .. "_" .. i) end
	end
	PH.at(row * 14, function()
		for _, tie in ties do tie:Destroy() end
	end)
end
PH.run()
