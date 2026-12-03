-- physics: frames=45 context=server tags=contact,edge,control
-- The central support withdraws from a cube with one touching floor edge and open space on the other side.

local V = Vector3.new

local function block(name, x, y, z, size, anchored)
	return PH.part({
		Name = name, Position = V(x, y, z), Size = size,
		Anchored = anchored or false,
	})
end

local strip = block("Strip", 0, -0.5, 0, V(2, 1, 40), true)
block("LeftBase", -21, -0.5, 0, V(40, 1, 40), true)
local cube = block("Cube", 0, 1, 0, V(2, 2, 2))
PH.trace(cube)
PH.at(20, function() strip.CanCollide = false end)
PH.run()
