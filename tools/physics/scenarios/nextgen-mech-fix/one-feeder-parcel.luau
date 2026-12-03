-- physics: frames=14 context=server tags=control
-- Isolate the first support or surface encounter in the round-two fixture.

local V = Vector3.new

local function block(name, x, y, z, size, anchored)
	return PH.part({
		Name = name, Position = V(x, y, z), Size = size,
		Anchored = anchored or false,
	})
end

local bed = block("Feeder", -6, 2, -4, V(10, 0.6, 4), true)
bed.AssemblyLinearVelocity = V(7, 0, 3)
local parcel = block("North", -8, 3.2, -3.5, V(1.6, 1.6, 1.6))
PH.trace(parcel)
PH.run()
