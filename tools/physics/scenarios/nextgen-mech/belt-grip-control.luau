-- physics: frames=48 context=server tags=belt,friction
-- A single horizontal moving surface accelerates a free parcel from rest.

local V = Vector3.new

local function block(name, x, y, z, size, anchored)
	return PH.part({
		Name = name, Position = V(x, y, z), Size = size,
		Anchored = anchored or false,
	})
end

local belt = block("Belt", 0, 8, 0, V(40, 1, 6), true)
belt.AssemblyLinearVelocity = V(16, 0, 0)
local parcel = block("Parcel", 0, 9.55, 0, Vector3.one * 2)
parcel.CustomPhysicalProperties = PhysicalProperties.new(1, 0.8, 0)
PH.trace(parcel)
PH.run()
