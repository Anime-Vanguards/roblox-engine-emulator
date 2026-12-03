-- physics: frames=55 context=server tags=control
-- Isolate the first support or surface encounter in the round-two fixture.

local V = Vector3.new

local function block(name, x, y, z, size, anchored)
	return PH.part({
		Name = name, Position = V(x, y, z), Size = size,
		Anchored = anchored or false,
	})
end

local foot = block("Foot", 0, 2, 0, V(1, 4, 3), true)
local slab = block("Slab1_2", -1, 4.35, 0, V(2.98, 0.7, 3.2))
PH.trace(slab)
PH.at(15, function() foot:Destroy() end)
PH.run()
