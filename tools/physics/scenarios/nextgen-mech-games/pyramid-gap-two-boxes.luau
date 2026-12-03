-- physics: frames=105 context=server tags=stack,contact,control
-- A two-box column retains the pyramid’s exact-width opening and support release.

local V = Vector3.new

local function block(name, x, y, z, size, anchored)
	return PH.part({
		Name = name, Position = V(x, y, z), Size = size,
		Anchored = anchored or false,
	})
end

local strip = block("Strip", 0, -0.5, 0, V(2, 1, 40), true)
for _, side in {-1, 1} do
	block("Base", side * 21, -0.5, 0, V(40, 1, 40), true)
end
for level = 1, 2 do
	local center = block("Center" .. level, 0, level * 2 - 1, 0, V(2, 2, 2))
	PH.trace(center)
end
PH.at(20, function() strip.CanCollide = false end)
PH.run()
