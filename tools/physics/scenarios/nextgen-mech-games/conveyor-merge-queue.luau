-- physics: frames=125 context=server tags=conveyor,friction,chaotic
-- Two feeder belts move parcels into a common discharge belt behind a retracting stop.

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
for _, side in {-1, 1} do
	local bed = block("Feeder", -6, 2, side * 4, V(10, 0.6, 4), true)
	bed.AssemblyLinearVelocity = V(7, 0, -side * 3)
	local parcel = block("Parcel", -8, 3.2, side * 3.5, V(1.6, 1.6, 1.6))
	PH.trace(parcel, if side < 0 then "North" else "South")
end
local takeoff = block("Discharge", 1, 2, 0, V(18, 0.6, 4), true)
takeoff.AssemblyLinearVelocity = V(11, 0, 0)
local stop = block("Stop", 2.5, 3.3, 0, V(0.3, 2.5, 4), true)
PH.at(82, function() stop.CanCollide = false end)
PH.run()
