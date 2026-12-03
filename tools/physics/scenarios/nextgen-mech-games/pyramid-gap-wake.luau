-- physics: frames=105 context=server tags=stack,contact,wake,control
-- One centered cube gets downward velocity when the two-stud support strip withdraws.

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
local center = block("Center1", 0, 1, 0, V(2, 2, 2))
PH.trace(center)
PH.at(20, function()
	strip.CanCollide = false
	center.AssemblyLinearVelocity = V(0, -1, 0)
end)
PH.run()
