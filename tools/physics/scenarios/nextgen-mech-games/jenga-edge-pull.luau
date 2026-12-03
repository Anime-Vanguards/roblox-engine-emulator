-- physics: frames=95 context=server tags=tower,friction,chaotic
-- A slider extracts the outside block from the third tier of an eight-tier tower.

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
local slider
for level = 1, 8 do
	for col = -1, 1 do
		local odd = level % 2 == 1
		local p = block("Block", if odd then 0 else col * 1.04, level - 0.5, if odd then col * 1.04 else 0, if odd then V(3.1, 1, 1) else V(1, 1, 3.1))
		if level == 3 and col == 1 then
			slider = p
			p.Name = "Slider"
			PH.trace(p)
		elseif col == 0 and (level == 4 or level == 8) then
			p.Name = "Tier" .. level
			PH.trace(p)
		end
	end
end
PH.at(30, function() slider.AssemblyLinearVelocity = V(42, 0, 0) end)
PH.run()
