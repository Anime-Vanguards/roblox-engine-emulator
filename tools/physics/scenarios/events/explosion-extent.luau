-- physics: frames=5 context=server tags=explosion studio-version=0.747
workspace.Gravity = 0
local marker = PH.part({ Name = "Marker", Position = Vector3.new(0, 400, 0), Anchored = true })
PH.trace(marker)
local cases = {
	{ "FloorInside", Vector3.new(120, 1, 80), Vector3.zero, 10 },
	{ "FloorAbove", Vector3.new(120, 1, 80), Vector3.new(0, -0.9, 0), 10 },
	{ "FloorWide", Vector3.new(120, 1, 80), Vector3.new(0, -0.9, 0), 30 },
	{ "FloorHuge", Vector3.new(120, 1, 80), Vector3.new(0, -0.9, 0), 100 },
	{ "Plate10", Vector3.new(10, 1, 10), Vector3.new(0, -0.9, 0), 10 },
	{ "Plate19", Vector3.new(19, 1, 19), Vector3.new(0, -0.9, 0), 10 },
	{ "Plate20", Vector3.new(20, 1, 20), Vector3.new(0, -0.9, 0), 10 },
	{ "Plate21", Vector3.new(21, 1, 21), Vector3.new(0, -0.9, 0), 10 },
	{ "Plate30", Vector3.new(30, 1, 30), Vector3.new(0, -0.9, 0), 10 },
	{ "Plate40", Vector3.new(40, 1, 40), Vector3.new(0, -0.9, 0), 10 },
	{ "Plate60", Vector3.new(60, 1, 60), Vector3.new(0, -0.9, 0), 10 },
	{ "Plate80", Vector3.new(80, 1, 80), Vector3.new(0, -0.9, 0), 10 },
	{ "Rod", Vector3.new(120, 1, 1), Vector3.new(0, -0.9, 0), 10 },
	{ "Cube", Vector3.one * 22, Vector3.new(0, -11.4, 0), 10 },
	{ "CubeLarge", Vector3.one * 90, Vector3.zero, 10 },
	{ "OutsideSphere", Vector3.one * 2, Vector3.new(7, 7, 7), 10 },
	{ "OutsideSphere2", Vector3.one * 2, Vector3.new(9.75, 9.75, 0), 10 },
	{ "OutsideBox", Vector3.one * 2, Vector3.new(11.25, 0, 0), 10 },
	{ "Tangent", Vector3.one * 2, Vector3.new(11, 0, 0), 10 },
	{ "OutsideRound", Vector3.one * 2, Vector3.new(11, 0.125, 0), 10 },
}
for i, case in cases do
	local name, size, offset, radius = table.unpack(case)
	local origin = Vector3.new(i * 256, 150, 0)
	PH.part({ Name = name, Position = origin + offset, Size = size, Anchored = true, CanCollide = false })
	local blast = Instance.new("Explosion")
	blast.Position, blast.BlastRadius, blast.BlastPressure = origin, radius, 0
	blast.ExplosionType = Enum.ExplosionType.NoCraters
	PH.watch(blast.Hit, "hit", function(p, dist) return string.format("%s %.7g", p.Name, dist) end)
	PH.at(3, function() blast.Parent = workspace end)
end
PH.run()
