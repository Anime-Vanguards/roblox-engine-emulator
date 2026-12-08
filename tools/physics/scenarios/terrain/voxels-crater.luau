-- physics: frames=5 context=server tags=terrain,voxels,explosion,probe
-- L9 P1 probe: every cell's material and occupancy after an Explosion, by BlastRadius, BlastPressure, ExplosionType, centre offset and material.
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

local R, W, A = Enum.Material.Rock, Enum.Material.Water, Enum.Material.Air
local Craters, NoCraters = Enum.ExplosionType.Craters, Enum.ExplosionType.NoCraters
-- { name, base fills { CFrame offset, size, material }, explosion offset, BlastRadius, BlastPressure, ExplosionType, dump half-size }
local rock = { { CFrame.new(), V(48, 48, 48), R } }
local cases = {
	{ "r1", rock, V(0, 0, 0), 1, 500000, Craters, 20 },
	{ "r4", rock, V(0, 0, 0), 4, 500000, Craters, 20 },
	{ "r6.5", rock, V(0, 0, 0), 6.5, 500000, Craters, 20 },
	{ "r8", rock, V(0, 0, 0), 8, 500000, Craters, 20 },
	{ "r12", rock, V(0, 0, 0), 12, 500000, Craters, 20 },
	{ "r20", { { CFrame.new(), V(64, 64, 64), R } }, V(0, 0, 0), 20, 500000, Craters, 28 },
	{ "r8-centre", rock, V(2, 2, 2), 8, 500000, Craters, 20 },
	{ "r8-mixed", rock, V(1, 0.5, 1.5), 8, 500000, Craters, 20 },
	{ "r8-p-6080", rock, V(0, 0, 0), 8, -6080, Craters, 20 },
	{ "r8-p0", rock, V(0, 0, 0), 8, 0, Craters, 20 },
	{ "r8-p1", rock, V(0, 0, 0), 8, 1, Craters, 20 },
	{ "r8-p6080", rock, V(0, 0, 0), 8, 6080, Craters, 20 },
	{ "r8-nocraters", rock, V(0, 0, 0), 8, 500000, NoCraters, 20 },
	{ "r8-water", { { CFrame.new(), V(48, 48, 48), W } }, V(0, 0, 0), 8, 500000, Craters, 20 },
	{ "r8-rock-water", { { CFrame.new(0, 0, -12), V(48, 48, 24), R }, { CFrame.new(0, 0, 12), V(48, 48, 24), W } }, V(0, 0, 0), 8, 500000, Craters, 20 },
	-- centre 4 studs below the top face of the rock, so half the blast sphere is in Air
	{ "r8-surface", { { CFrame.new(0, -12, 0), V(48, 24, 48), R } }, V(0, -4, 0), 8, 500000, Craters, 20 },
}

for i, case in cases do
	local name, fills, offset, radius, pressure, kind, half = case[1], case[2], case[3], case[4], case[5], case[6], case[7]
	local centre = V(160 * i, 160, 0)
	for _, fill in fills do terrain:FillBlock(CFrame.new(centre) * fill[1], fill[2], fill[3]) end
	local e = Instance.new("Explosion")
	e.Position, e.BlastRadius, e.BlastPressure = centre + offset, radius, pressure
	e.DestroyJointRadiusPercent, e.ExplosionType = 0, kind
	PH.at(2, function() e.Parent = workspace end)
	PH.at(4, function() dump(name, centre, half) end)
	PH.at(5, function() terrain:FillBlock(CFrame.new(centre), Vector3.one * 72, A) end)
end
PH.run()
