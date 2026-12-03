-- physics: frames=95 context=server tags=tower,friction,control
-- One crossing block rests on the extracted Jenga slider.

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
local slider = block("Slider", 0, 0.5, 0, V(3.1, 1, 1))
local top = block("Top", 0, 1.5, 0, V(1, 1, 3.1))
PH.at(30, function() slider.AssemblyLinearVelocity = V(42, 0, 0) end)
PH.trace(slider)
PH.trace(top)
PH.run()
