-- physics: frames=105 context=server tags=stack,contact,control
-- A single two-stud box sits directly above the pyramid’s two-stud floor opening.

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
for level = 1, 1 do
	local center = block("Center" .. level, 0, level * 2 - 1, 0, V(2, 2, 2))
	PH.trace(center)
end
PH.at(20, function() strip.CanCollide = false end)
PH.run()
