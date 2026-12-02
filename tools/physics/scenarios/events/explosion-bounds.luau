-- physics: frames=5 context=server tags=explosion studio-version=0.747
workspace.Gravity = 0
local origin = Vector3.new(0, 100, 0)
local function part(name, offset, size, anchored)
	local p = PH.part({ Name = name, Position = origin + offset, Size = size, Anchored = anchored, CanCollide = false })
	if not anchored then p:SetNetworkOwner(nil) end
	return p
end
PH.trace(part("LargeFloor", Vector3.new(0, -0.9, 0), Vector3.new(120, 1, 80), true))
part("LargeCube", Vector3.zero, Vector3.one * 22, true)
part("MediumCube", Vector3.zero, Vector3.one * 10, true)
part("Diagonal", Vector3.new(7, 7, 0), Vector3.one * 2, true)
part("Corner", Vector3.new(6.7, 6.7, 6.7), Vector3.one * 2, true)
part("Axial", Vector3.new(10.75, 0, 0), Vector3.one * 2, true)
part("Tangent", Vector3.new(11, 0, 0), Vector3.one * 2, true)
part("Beyond", Vector3.new(11.25, 0, 0), Vector3.one * 2, true)
part("HeavyFloor", Vector3.new(0, -0.9, 0), Vector3.new(120, 1, 80), false)
local e = Instance.new("Explosion")
e.Position, e.BlastPressure, e.BlastRadius = origin, 0, 10
e.ExplosionType = Enum.ExplosionType.NoCraters
PH.watch(e.Hit, "hit", function(p, dist) return string.format("%s %.7g", p.Name, dist) end)
PH.at(3, function() e.Parent = workspace end)
PH.run()
