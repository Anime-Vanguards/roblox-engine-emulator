-- physics: frames=36 context=server tags=island,rod
-- An axial impulse enters a free 1-body control in zero gravity.

local V = Vector3.new

local function block(name, x, y, z, size, anchored)
	return PH.part({
		Name = name, Position = V(x, y, z), Size = size,
		Anchored = anchored or false,
	})
end

workspace.Gravity = 0
local cart = block("Cart", 2, 12, 0, Vector3.one)
PH.trace(cart)
PH.at(8, function() cart:ApplyImpulse(V(18, 0, 0) * cart.AssemblyMass) end)
PH.run()
