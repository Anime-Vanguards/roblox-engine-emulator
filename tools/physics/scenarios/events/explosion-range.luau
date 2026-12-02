-- physics: frames=5 context=server tags=explosion,limits studio-version=0.747
workspace.Gravity = 0
PH.trace(PH.part({ Name = "Marker", Position = Vector3.new(0, 400, 0), Anchored = true }))
local property = Instance.new("Explosion")
for _, key in { "BlastRadius", "BlastPressure", "DestroyJointRadiusPercent", "ExplosionType" } do
	PH.note(key .. "-default", tostring(property[key]))
end
for _, entry in { {"BlastRadius", -1}, {"BlastRadius", 150}, {"BlastPressure", -5}, {"DestroyJointRadiusPercent", -0.5}, {"DestroyJointRadiusPercent", 1.5} } do
	local ok = pcall(function() property[entry[1]] = entry[2] end)
	PH.note(entry[1] .. tostring(entry[2]), tostring(ok) .. " " .. tostring(property[entry[1]]))
end
for i, radius in { 2, 10, 30 } do
	local origin = Vector3.new(i * 480, 128, 0)
	local e = Instance.new("Explosion")
	e.Position, e.BlastRadius, e.BlastPressure = origin, radius, 0
	for j, ratio in { 1.90, 1.99, 2, 2.01, 2.10 } do
		local reach = radius * ratio
		for _, kind in { Enum.PartType.Ball, Enum.PartType.Block, Enum.PartType.Cylinder } do
			local size
			if kind == Enum.PartType.Ball then size = Vector3.one * (2 * reach)
			elseif kind == Enum.PartType.Block then size = Vector3.new(2, 3, 6) * (2 * reach / 7)
			else size = Vector3.new(6, 8, 8) * (reach / 5) end
			PH.part({ Name = kind.Name .. tostring(j), Shape = kind, Position = origin, Size = size, Anchored = true, CanCollide = false })
		end
	end
	PH.watch(e.Hit, "r" .. tostring(radius), function(p) return p.Name end)
	PH.at(3, function() e.Parent = workspace end)
end
PH.run()
