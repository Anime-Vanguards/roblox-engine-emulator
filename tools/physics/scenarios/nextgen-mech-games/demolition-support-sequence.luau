-- physics: frames=110 context=server tags=demolition,stack,chaotic
-- Two timed support releases propagate through staggered loose floors.

local V = Vector3.new

local function block(name, x, y, z, size, anchored)
	return PH.part({
		Name = name, Position = V(x, y, z), Size = size,
		Anchored = anchored or false,
	})
end

local function floor()
	return block("Floor", 0, -0.5, 0, V(140, 1, 100), true)
end

floor()
local props = {}
for i = -2, 2 do
	props[i] = block("Foot", i * 3, 2, 0, V(1, 4, 3), true)
end
for level = 1, 3 do
	for i = 1, 4 do
		local x = (i - 2.5) * 3 + (level % 2) * 0.5
		local slab = block("Slab", x, 4.35 + (level - 1) * 2.7, 0, V(2.98, 0.7, 3.2))
		if i == 2 or i == 4 then PH.trace(slab, "Slab" .. level .. "_" .. i) end
		if level < 3 then block("Post", x + 0.3, 5.7 + (level - 1) * 2.7, 0, V(0.75, 2, 2.5)) end
	end
end
PH.at(15, function() props[-1]:Destroy() end)
PH.at(42, function() props[1]:Destroy() end)
PH.run()
