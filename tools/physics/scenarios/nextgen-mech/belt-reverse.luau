-- physics: frames=110 context=server tags=belt,friction,parcel
-- The receiving belt reverses underneath a parcel during transfer.

local V = Vector3.new

local function block(name, x, y, z, size, anchored)
	return PH.part({
		Name = name, Position = V(x, y, z), Size = size,
		Anchored = anchored or false,
	})
end

local entry = block("Entry", -6, 8, 0, V(12, 1, 6), true)
local exit = block("Exit", 6.2, 8, 0, V(12, 1, 6), true)
entry.AssemblyLinearVelocity = V(16, 0, 0)
exit.AssemblyLinearVelocity = V(5, 0, 0)
local parcel = block("Parcel", -7, 9.55, 0, V(2, 2, 2))
parcel.CustomPhysicalProperties = PhysicalProperties.new(1, 0.8, 0)
PH.trace(parcel)
PH.at(50, function() exit.AssemblyLinearVelocity = V(-10, 0, 0) end)
PH.at(110, function()
	PH.note("left-entry", parcel.Position.X > 0)
end)
PH.run()
