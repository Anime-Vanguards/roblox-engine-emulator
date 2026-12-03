-- physics: frames=85 context=server tags=control
-- Isolate the first support or surface encounter in the round-two fixture.

local V = Vector3.new

local function block(name, x, y, z, size, anchored)
	return PH.part({
		Name = name, Position = V(x, y, z), Size = size,
		Anchored = anchored or false,
	})
end

local function ball(name, x, y, z, diameter)
	local p = block(name, x, y, z, Vector3.one * diameter)
	p.Shape = Enum.PartType.Ball
	return p
end

local support = block("Support", 0, 7.5, 0, V(4, 1, 4), true)
local center = block("Center5", 0, 9, 0, V(2, 2, 2))
local bead = ball("Bead", 0.8, 17, 0.3, 3)
PH.trace(center)
PH.trace(bead)
PH.run()
