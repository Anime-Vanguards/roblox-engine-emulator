-- physics: frames=3 context=server tags=terrain,voxels,probe
-- L9 P1 probe: ReadVoxels, WriteVoxels and Fill* edge cases (empty, unaligned and oversized regions, bad resolutions, wrong shapes and
-- materials, clamped occupancy): each call's result shape or error text, and what a successful odd call left in the voxels.
local terrain = workspace.Terrain
local V = Vector3.new
PH.trace(PH.part({ Name = "Marker", Position = V(0, 400, 0), Anchored = true }))

local codes = { Air = "A", Rock = "R", Water = "W", Grass = "G", Ice = "I" }
local function show(value)
	if type(value) == "table" then
		local a = #value
		local b = if type(value[1]) == "table" then #value[1] else -1
		local c = if b > 0 and type(value[1][1]) == "table" then #value[1][1] else -1
		local first = if c > 0 then value[1][1][1] else nil
		local firstText = if typeof(first) == "EnumItem" then first.Name elseif first ~= nil then string.format("%.9g", first) else "-"
		return string.format("table#%d#%d#%d size=%s first=%s", a, b, c, tostring(value.Size), firstText)
	elseif type(value) == "number" then
		return string.format("%.9g", value)
	end
	return typeof(value) .. ":" .. tostring(value)
end
local function try(label, fn)
	local result = table.pack(pcall(fn))
	if not result[1] then PH.note(label, "error " .. tostring(result[2])); return end
	local out = { "ok", tostring(result.n - 1) }
	for i = 2, result.n do table.insert(out, show(result[i])) end
	PH.note(label, table.concat(out, " "))
end
-- Every cell in the aligned region around `centre`: <material code><occupancy>, then the sum
local function cells(label, centre, half)
	local region = Region3.new(centre - Vector3.one * half, centre + Vector3.one * half):ExpandToGrid(4)
	local ok, materials, occupancy = pcall(function() return terrain:ReadVoxels(region, 4) end)
	if not ok or type(occupancy) ~= "table" then PH.note(label, "unavailable " .. tostring(materials)); return end
	local out, total = {}, 0
	for x, plane in ipairs(occupancy) do
		for y, line in ipairs(plane) do
			for z, value in ipairs(line) do
				local material = materials[x][y][z]
				total += value
				table.insert(out, (codes[material.Name] or material.Name) .. string.format("%.9g", value))
			end
		end
	end
	PH.note(label, string.format("%.9g ", total) .. table.concat(out, ","))
end

local R, W, G, I, A = Enum.Material.Rock, Enum.Material.Water, Enum.Material.Grass, Enum.Material.Ice, Enum.Material.Air
local slot = 0
local function centre()
	slot += 1
	return V(64 * slot, 128, 0)
end
local used = {}
local function at(c)
	table.insert(used, c)
	return c
end
local function box(c, half) return Region3.new(c - Vector3.one * half, c + Vector3.one * half) end

PH.at(1, function()
	-- ReadVoxels: shapes and errors
	local c = at(centre())
	try("read-empty", function() return terrain:ReadVoxels(box(c, 8), 4) end)
	try("read-unaligned", function() return terrain:ReadVoxels(Region3.new(c + V(1, 1, 1), c + V(9, 9, 9)), 4) end)
	try("read-unaligned-expanded", function() return terrain:ReadVoxels(Region3.new(c + V(1, 1, 1), c + V(9, 9, 9)):ExpandToGrid(4), 4) end)
	try("read-res-2", function() return terrain:ReadVoxels(box(c, 8), 2) end)
	try("read-res-8", function() return terrain:ReadVoxels(box(c, 8), 8) end)
	try("read-res-0", function() return terrain:ReadVoxels(box(c, 8), 0) end)
	try("read-res-4.5", function() return terrain:ReadVoxels(box(c, 8), 4.5) end)
	try("read-res-string", function() return terrain:ReadVoxels(box(c, 8), "4") end)
	try("read-res-missing", function() return (terrain.ReadVoxels :: any)(terrain, box(c, 8)) end)
	try("read-region-nil", function() return (terrain.ReadVoxels :: any)(terrain, nil, 4) end)
	try("read-dot-call", function() return (terrain.ReadVoxels :: any)(box(c, 8), 4) end)
	try("read-zero-size", function() return terrain:ReadVoxels(Region3.new(c, c), 4) end)
	try("read-one-cell", function() return terrain:ReadVoxels(Region3.new(c, c + V(4, 4, 4)), 4) end)
	try("read-flat", function() return terrain:ReadVoxels(Region3.new(c, c + V(16, 0, 16)), 4) end)
	-- 162^3 cells, just over 2^22
	try("read-over-limit", function() return terrain:ReadVoxels(Region3.new(V(0, 0, 0), V(648, 648, 648)), 4) end)

	-- WriteVoxels: clamping and odd material/occupancy pairs, read back cell by cell (x, then y, then z)
	local w = at(centre())
	local region = Region3.new(w, w + V(8, 8, 8))
	local materials = { { { R, W }, { G, A } }, { { R, R }, { I, R } } }
	-- in range: Air at 1, Rock at 0, partial Water and Grass
	local occupancy = { { { 1, 0.5 }, { 0.25, 1 } }, { { 0, 1 }, { 1, 0.333 } } }
	try("write-odd", function() return terrain:WriteVoxels(region, 4, materials, occupancy) end)
	cells("write-odd-cells", w + V(4, 4, 4), 4)
	-- out of range: 1.5 and -0.5
	local w1 = at(centre())
	local wild = { { { 1.5, -0.5 }, { 2, -1 } }, { { 0.5, 0.5 }, { 0.5, 0.5 } } }
	try("write-out-of-range", function()
		return terrain:WriteVoxels(Region3.new(w1, w1 + V(8, 8, 8)), 4, { { { R, R }, { R, R } }, { { R, R }, { R, R } } }, wild)
	end)
	cells("write-out-of-range-cells", w1 + V(4, 4, 4), 4)
	local w2 = at(centre())
	try("write-mismatch-shape", function() return terrain:WriteVoxels(Region3.new(w2, w2 + V(12, 8, 8)), 4, materials, occupancy) end)
	try("write-occupancy-short", function()
		return terrain:WriteVoxels(Region3.new(w2, w2 + V(8, 8, 8)), 4, materials, { { { 1, 1 }, { 1, 1 } }, { { 1, 1 }, { 1 } } })
	end)
	try("write-unaligned", function() return terrain:WriteVoxels(Region3.new(w2 + V(1, 0, 0), w2 + V(9, 8, 8)), 4, materials, occupancy) end)
	try("write-res-2", function() return terrain:WriteVoxels(Region3.new(w2, w2 + V(4, 4, 4)), 2, materials, occupancy) end)
	try("write-plastic", function()
		local P = Enum.Material.Plastic
		return terrain:WriteVoxels(Region3.new(w2, w2 + V(8, 8, 8)), 4, { { { P, P }, { P, P } }, { { P, P }, { P, P } } }, occupancy)
	end)
	cells("write-errors-cells", w2 + V(4, 4, 4), 8)

	-- Fill*: odd arguments, each with what it left
	for _, case in {
		{ "fillblock-zero", function(c) terrain:FillBlock(CFrame.new(c), V(0, 0, 0), R) end },
		{ "fillblock-negative", function(c) terrain:FillBlock(CFrame.new(c), V(-8, 8, 8), R) end },
		{ "fillblock-plastic", function(c) terrain:FillBlock(CFrame.new(c), V(8, 8, 8), Enum.Material.Plastic) end },
		{ "fillblock-air-on-air", function(c) terrain:FillBlock(CFrame.new(c), V(8, 8, 8), A) end },
		{ "fillblock-no-material", function(c) (terrain.FillBlock :: any)(terrain, CFrame.new(c), V(8, 8, 8)) end },
		{ "fillball-r0", function(c) terrain:FillBall(c, 0, R) end },
		{ "fillball-negative", function(c) terrain:FillBall(c, -4, R) end },
		{ "fillball-plastic", function(c) terrain:FillBall(c, 4, Enum.Material.Plastic) end },
		{ "fillwedge-plastic", function(c) terrain:FillWedge(CFrame.new(c), V(8, 8, 8), Enum.Material.Plastic) end },
		{ "fillwedge-zero", function(c) terrain:FillWedge(CFrame.new(c), V(0, 8, 8), R) end },
		{ "fillregion-aligned", function(c) terrain:FillRegion(Region3.new(c, c + V(8, 4, 8)), 4, R) end },
		{ "fillregion-unaligned", function(c) terrain:FillRegion(Region3.new(c + V(1, 0, 0), c + V(9, 4, 8)), 4, R) end },
	} do
		local c = at(centre())
		try(case[1], function() return case[2](c) end)
		cells(case[1] .. "-cells", c, 8)
	end

	-- CountCells and the returned arrays' Size after a plain 24-stud fill
	local f = at(centre())
	terrain:FillBlock(CFrame.new(f), V(24, 24, 24), R)
	try("countcells", function() return terrain:CountCells() end)
	try("read-filled", function() return terrain:ReadVoxels(box(f, 12), 4) end)
end)
PH.at(3, function()
	for _, c in used do terrain:FillBlock(CFrame.new(c), Vector3.one * 32, A) end
end)
PH.run()
