-- physics: frames=3 context=server tags=terrain,voxels,probe
-- L9 P1 probe: every cell's material and occupancy (ReadVoxels, resolution 4) after FillBlock on the grid, off it, below a cell, rotated, and over earlier fills.
local terrain = workspace.Terrain
local V = Vector3.new
PH.trace(PH.part({ Name = "Marker", Position = V(0, 400, 0), Anchored = true }))

local codes = { Air = "A", Rock = "R", Water = "W", Grass = "G", Ice = "I" }
-- One note per x plane: y lines split by "/", z cells by ",", each cell <material code><occupancy>; then the sum, the solid
-- cell count, the cell counts per axis and the region's minimum corner.
local function dump(label, centre, half)
	local region = Region3.new(centre - Vector3.one * half, centre + Vector3.one * half):ExpandToGrid(4)
	local ok, materials, occupancy = pcall(function() return terrain:ReadVoxels(region, 4) end)
	if not ok then PH.note(label, "error " .. tostring(materials)); return end
	if type(occupancy) ~= "table" then PH.note(label, "unavailable"); return end
	local total, solid = 0, 0
	for x, plane in ipairs(occupancy) do
		local lines = table.create(#plane)
		for y, line in ipairs(plane) do
			local cells = table.create(#line)
			for z, value in ipairs(line) do
				local material = materials[x][y][z]
				total += value
				if value > 0 then solid += 1 end
				cells[z] = (codes[material.Name] or material.Name) .. string.format("%.9g", value)
			end
			lines[y] = table.concat(cells, ",")
		end
		PH.note(label .. "-x" .. x, table.concat(lines, "/"))
	end
	local size = if typeof(materials.Size) == "Vector3" then materials.Size else Vector3.zero
	local low = region.CFrame.Position - region.Size / 2
	PH.note(label .. "-sum", string.format("%.9g %d %d %d %d %g %g %g", total, solid, size.X, size.Y, size.Z, low.X, low.Y, low.Z))
end

local R, W, G, A = Enum.Material.Rock, Enum.Material.Water, Enum.Material.Grass, Enum.Material.Air
-- Each case: its fills in order, as { CFrame relative to the case centre, size, material }. Cell faces lie on multiples of 4.
local cases = {
	{ "aligned", { { CFrame.new(), V(24, 24, 24), R } } },
	{ "offset", { { CFrame.new(1, 0.5, 2), V(24, 24, 24), R } } },
	{ "odd-size", { { CFrame.new(), V(10, 6, 14), R } } },
	{ "odd-both", { { CFrame.new(1.5, -0.75, 0.25), V(9, 5, 13), R } } },
	{ "sub-cell-corner", { { CFrame.new(), V(2, 2, 2), R } } },
	{ "sub-cell-centre", { { CFrame.new(2, 2, 2), V(2, 2, 2), R } } },
	{ "sub-cell-3", { { CFrame.new(2, 2, 2), V(3, 3, 3), R } } },
	{ "thin-x1", { { CFrame.new(2, 2, 2), V(1, 4, 4), R } } },
	{ "yaw45", { { CFrame.Angles(0, math.pi / 4, 0), V(16, 16, 16), R } } },
	{ "tilted", { { CFrame.new(0.5, 0, -1) * CFrame.Angles(0.3, 0.5, 0.7), V(12, 8, 20), R } } },
	{ "grass", { { CFrame.new(), V(16, 8, 16), G } } },
	{ "water-odd", { { CFrame.new(), V(10, 6, 14), W } } },
	{ "rock-then-rock", { { CFrame.new(), V(10, 6, 14), R }, { CFrame.new(3, 0, 0), V(10, 6, 14), R } } },
	{ "rock-then-water", { { CFrame.new(), V(10, 6, 14), R }, { CFrame.new(3, 1, 0), V(10, 6, 14), W } } },
	{ "water-then-rock", { { CFrame.new(), V(10, 6, 14), W }, { CFrame.new(3, 1, 0), V(10, 6, 14), R } } },
	{ "rock-then-grass", { { CFrame.new(), V(24, 24, 24), R }, { CFrame.new(4, 4, 4), V(8, 8, 8), G } } },
	{ "rock-then-air", { { CFrame.new(), V(24, 24, 24), R }, { CFrame.new(1, 0.5, 2), V(10, 6, 14), A } } },
}

for i, case in cases do
	local name, fills = case[1], case[2]
	local centre = V(128 * i, 128, 0)
	PH.at(1, function()
		for _, fill in fills do terrain:FillBlock(CFrame.new(centre) * fill[1], fill[2], fill[3]) end
	end)
	PH.at(2, function() dump(name, centre, 16) end)
	PH.at(3, function() terrain:FillBlock(CFrame.new(centre), Vector3.one * 48, A) end)
end
PH.run()
