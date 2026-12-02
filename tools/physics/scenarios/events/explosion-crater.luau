-- physics: frames=5 context=server tags=explosion,terrain studio-version=0.747
local terrain = workspace.Terrain
PH.trace(PH.part({ Name = "Marker", Position = Vector3.new(0, 300, 48), Anchored = true }))
local function voxels(centre)
	local extent = Vector3.one * 16
	local region = Region3.new(centre - extent, centre + extent):ExpandToGrid(4)
	return terrain:ReadVoxels(region, 4)
end
for i, case in { { 4, Enum.Material.Rock }, { 8, Enum.Material.Rock }, { 12, Enum.Material.Rock }, { 8, Enum.Material.Water } } do
	local radius, material = table.unpack(case)
	local name = material.Name .. tostring(radius)
	local origin = Vector3.new(i * 192, 96, 128)
	local ref = origin + Vector3.xAxis * 64
	for _, centre in { origin, ref } do terrain:FillBlock(CFrame.new(centre), Vector3.one * 32, material) end
	local e = Instance.new("Explosion")
	e.Position, e.BlastRadius, e.BlastPressure = origin, radius, 500000
	e.DestroyJointRadiusPercent, e.ExplosionType = 0, Enum.ExplosionType.Craters
	PH.at(2, function()
		terrain:FillBall(ref, radius, Enum.Material.Air)
		e.Parent = workspace
	end)
	PH.at(4, function()
		local mat, occ = voxels(origin)
		local refMat, refOcc = voxels(ref)
		if type(occ) ~= "table" or type(refOcc) ~= "table" then PH.note(name, "unavailable"); return end
		local total, comparison, different, maxDifference = 0, 0, 0, 0
		for x, plane in ipairs(occ) do
			for y, line in ipairs(plane) do
				for z, value in ipairs(line) do
					local other = refOcc[x][y][z]
					total += value
					comparison += other
					if value ~= other or mat[x][y][z] ~= refMat[x][y][z] then different += 1 end
					maxDifference = math.max(maxDifference, math.abs(value - other))
				end
			end
		end
		PH.note(name, string.format("%.8g %.8g %d %.8g", total, comparison, different, maxDifference))
	end)
	PH.at(5, function()
		for _, centre in { origin, ref } do terrain:FillBlock(CFrame.new(centre), Vector3.one * 32, Enum.Material.Air) end
	end)
end
PH.run()
