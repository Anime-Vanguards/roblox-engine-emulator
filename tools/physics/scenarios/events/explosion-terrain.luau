-- physics: frames=6 context=server tags=explosion,terrain studio-version=0.747
local terrain = workspace.Terrain
local witness = PH.part({ Name = "Marker", Position = Vector3.new(0, 400, 0), Anchored = true })
PH.trace(witness)
for i, settings in { { Enum.ExplosionType.NoCraters, 500000 }, { Enum.ExplosionType.Craters, 500000 }, { Enum.ExplosionType.Craters, 0 } } do
	local origin = Vector3.new(128 * i, 88, 128)
	local extent = Vector3.one * 12
	local region = Region3.new(origin - extent, origin + extent):ExpandToGrid(4)
	terrain:FillBlock(CFrame.new(origin), extent * 2, Enum.Material.Rock)
	local function read()
		local _, occupancy = terrain:ReadVoxels(region, 4)
		if type(occupancy) ~= "table" then return "unavailable" end
		local total = 0
		for _, slice in ipairs(occupancy) do
			for _, line in ipairs(slice) do
				for _, value in ipairs(line) do total += value end
			end
		end
		return total
	end
	local name = settings[1].Name .. tostring(settings[2])
	PH.note(name .. "-initial", read())
	local e = Instance.new("Explosion")
	e.Position, e.BlastPressure, e.BlastRadius = origin, settings[2], 8
	e.DestroyJointRadiusPercent, e.ExplosionType = 0, settings[1]
	PH.watch(e.Hit, name .. "-hit")
	PH.at(2, function() e.Parent = workspace end)
	PH.at(4, function() PH.note(name .. "-after", read()) end)
	PH.at(6, function() terrain:FillBlock(CFrame.new(origin), extent * 2, Enum.Material.Air) end)
end
PH.run()
