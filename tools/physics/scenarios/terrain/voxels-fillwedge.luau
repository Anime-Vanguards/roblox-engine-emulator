-- physics: frames=3 context=server tags=terrain,voxels,probe
-- L9 P1 probe: every cell's material and occupancy after FillWedge, including terrain/ball-roll-wedge's slope and floor at their own coordinates.
local terrain = workspace.Terrain
local V = Vector3.new
PH.trace(PH.part({ Name = "Marker", Position = V(0, 400, 0), Anchored = true }))

local codes = { Air = "A", Rock = "R", Water = "W", Grass = "G", Ice = "I" }
-- One note per x plane: y lines split by "/", z cells by ",", each cell <material code><occupancy>; then the sum, the solid
-- cell count, the cell counts per axis and the region's minimum corner.
local function dump(label, region)
	region = region:ExpandToGrid(4)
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

local R, W, A = Enum.Material.Rock, Enum.Material.Water, Enum.Material.Air

-- terrain/ball-roll-wedge's terrain, unchanged, read over the wedge and the floor under it
PH.at(1, function()
	terrain:FillBlock(CFrame.new(10, -4, 0), V(60, 8, 20), R)
	terrain:FillWedge(CFrame.new(-8, 4, 0) * CFrame.Angles(0, math.pi / 2, 0), V(16, 8, 24), R)
end)
PH.at(2, function() dump("replica-ball-roll-wedge", Region3.new(V(-24, -8, -16), V(12, 12, 16))) end)
PH.at(3, function() terrain:FillBlock(CFrame.new(10, 0, 0), V(80, 24, 32), A) end)

-- Wedges alone in Air (and one cut out of Rock), each around its own centre on a cell corner
local cases = {
	{ "plain", nil, CFrame.new(), V(12, 8, 16), R },
	{ "plain-offset", nil, CFrame.new(1, 0.5, 2), V(12, 8, 16), R },
	{ "aligned", nil, CFrame.new(), V(16, 8, 16), R },
	{ "yaw90", nil, CFrame.Angles(0, math.pi / 2, 0), V(16, 8, 24), R },
	{ "yaw30", nil, CFrame.Angles(0, math.pi / 6, 0), V(12, 8, 16), R },
	{ "upside-down", nil, CFrame.Angles(0, 0, math.pi), V(12, 8, 16), R },
	{ "steep", nil, CFrame.new(), V(4, 16, 8), R },
	{ "water", nil, CFrame.new(), V(12, 8, 16), W },
	{ "air-cut", V(24, 24, 24), CFrame.new(), V(12, 8, 16), A },
}
for i, case in cases do
	local name, base, offset, size, material = case[1], case[2], case[3], case[4], case[5]
	local centre = V(128 * i, 128, 0)
	PH.at(1, function()
		if base then terrain:FillBlock(CFrame.new(centre), base, R) end
		terrain:FillWedge(CFrame.new(centre) * offset, size, material)
	end)
	PH.at(2, function() dump(name, Region3.new(centre - Vector3.one * 16, centre + Vector3.one * 16)) end)
	PH.at(3, function() terrain:FillBlock(CFrame.new(centre), Vector3.one * 48, A) end)
end
PH.run()
