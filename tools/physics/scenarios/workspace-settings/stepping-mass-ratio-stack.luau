-- physics: frames=150 context=server tags=stepping,stack,mass-ratio,workspace-settings
-- A 1-density block carries a 1,000-density block on a floor beside a three-high stack of equal blocks; capture with --stepping Fixed and Adaptive to compare settling.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(40, 2, 20), Position = V(0, -1, 0), Anchored = true })
local light = PH.part({ Name = "Light", Size = V(2, 1, 2), Position = V(-5, 0.6, 0), CustomPhysicalProperties = PhysicalProperties.new(1, 0.5, 0) })
local heavy = PH.part({ Name = "Heavy", Size = V(2, 1, 2), Position = V(-5, 1.7, 0), CustomPhysicalProperties = PhysicalProperties.new(100, 0.5, 0) })
PH.trace(light)
PH.trace(heavy)
for k = 1, 3 do
	local block = PH.part({ Name = "Stack" .. k, Size = V(2, 1, 2), Position = V(5, k - 0.4 + 0.1 * k, 0) })
	PH.trace(block)
end

PH.run()
