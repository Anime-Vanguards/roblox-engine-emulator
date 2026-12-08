-- physics: frames=3 context=server tags=terrain,voxels,probe
-- L9 P1 probe: every cell's material and occupancy after FillBall, cutting Air out of Rock and filling Rock into Air, by radius and centre offset.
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
-- Ball centres relative to the case centre, which sits on a cell corner (multiples of 4).
local offsets = {
	corner = V(0, 0, 0),
	["cell-centre"] = V(2, 2, 2),
	half = V(0.5, 0, 0),
	mixed = V(1, 0.5, 1.5),
}
-- { name, base block size (cube, Rock or nil for none), base material, balls { offset, radius, material }, dump half-size }
local cases = {}
for _, base in { { "cut", 48, R, A }, { "fill", nil, nil, R } } do
	for _, ball in {
		{ "r2-corner", "corner", 2 }, { "r3-centre", "cell-centre", 3 }, { "r4-corner", "corner", 4 },
		{ "r6.5-corner", "corner", 6.5 }, { "r8-corner", "corner", 8 }, { "r12-corner", "corner", 12 },
		{ "r8-centre", "cell-centre", 8 }, { "r8-half", "half", 8 }, { "r8-mixed", "mixed", 8 },
	} do
		table.insert(cases, { base[1] .. "-" .. ball[1], base[2], base[3], { { offsets[ball[2]], ball[3], base[4] } }, 20 })
	end
end
-- events/explosion-terrain's geometry: a 24-stud Rock cube, radius 8 at its centre, summed over the +/-12 region (Studio: 216 -> 180.15625).
table.insert(cases, { "replica-explosion-terrain", 24, R, { { V(0, 0, 0), 8, A } }, 12 })
-- How balls combine: two Rock balls overlapping, Water over Rock, Rock over Water.
table.insert(cases, { "rock-union", nil, nil, { { V(0, 0, 0), 6, R }, { V(5, 0, 0), 6, R } }, 20 })
table.insert(cases, { "water-over-rock", 48, R, { { V(0, 0, 0), 6, W } }, 20 })
table.insert(cases, { "rock-over-water", 48, W, { { V(0, 0, 0), 6, R } }, 20 })

for i, case in cases do
	local name, baseSize, baseMaterial, balls, half = case[1], case[2], case[3], case[4], case[5]
	local centre = V(128 * i, 128, 0)
	PH.at(1, function()
		if baseSize then terrain:FillBlock(CFrame.new(centre), Vector3.one * baseSize, baseMaterial) end
		for _, ball in balls do terrain:FillBall(centre + ball[1], ball[2], ball[3]) end
	end)
	PH.at(2, function() dump(name, centre, half) end)
	PH.at(3, function() terrain:FillBlock(CFrame.new(centre), Vector3.one * 64, A) end)
end
PH.run()
