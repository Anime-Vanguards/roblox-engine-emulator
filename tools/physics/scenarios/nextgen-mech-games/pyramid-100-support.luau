-- physics: frames=105 context=server tags=stack,pyramid,chaotic
-- A narrow strip of floor withdraws from under a 100-box pyramid.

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
for level, width in {7, 5, 4, 3, 1} do
	for row = 1, width do
		for col = 1, width do
			local p = block("Box", (row - (width + 1) / 2) * 2, level * 2 - 1, (col - (width + 1) / 2) * 2, V(2, 2, 2))
			if row == math.ceil(width / 2) and col == math.ceil(width / 2) then
				p.Name = "Center" .. level
				PH.trace(p)
			end
		end
	end
end
PH.at(20, function() strip.CanCollide = false end)
PH.run()
