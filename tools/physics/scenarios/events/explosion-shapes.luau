-- physics: frames=7 context=server tags=explosion studio-version=0.747
workspace.Gravity = 0
local shapes = {
	{ "Cube", Vector3.one * 2, Enum.PartType.Block, Vector3.xAxis },
	{ "LongX", Vector3.new(4, 2, 1), Enum.PartType.Block, Vector3.xAxis },
	{ "LongY", Vector3.new(4, 2, 1), Enum.PartType.Block, Vector3.yAxis },
	{ "LongZ", Vector3.new(4, 2, 1), Enum.PartType.Block, Vector3.zAxis },
	{ "Diagonal", Vector3.new(4, 2, 1), Enum.PartType.Block, Vector3.new(1, 2, 3).Unit },
	{ "Rotated", Vector3.new(4, 2, 1), Enum.PartType.Block, Vector3.xAxis, CFrame.Angles(0, math.pi / 2, 0) },
	{ "Ball", Vector3.one * 2, Enum.PartType.Ball, Vector3.xAxis },
	{ "Disc", Vector3.new(1, 4, 4), Enum.PartType.Cylinder, Vector3.xAxis },
	{ "DiscEdge", Vector3.new(1, 4, 4), Enum.PartType.Cylinder, Vector3.zAxis },
}
for index, case in shapes do
	local name, size, shape, axis, rot = table.unpack(case)
	local centre = Vector3.new(index * 38, 100, 50)
	local p = PH.part({ Name = name, Size = size, Shape = shape, CFrame = CFrame.new(centre + axis * 4) * (rot or CFrame.identity),
		CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0) })
	p:SetNetworkOwner(nil)
	local e = Instance.new("Explosion")
	e.Position, e.BlastPressure, e.BlastRadius = centre, 6080, 8
	e.DestroyJointRadiusPercent, e.ExplosionType = 0, Enum.ExplosionType.NoCraters
	PH.watch(e.Hit, name .. "-hit", function(target, distance) return string.format("%s %.6g", target.Name, distance) end)
	PH.note(name .. "-mass", p.Mass)
	PH.at(3, function() e.Parent = workspace end)
	PH.trace(p)
end
PH.run()
