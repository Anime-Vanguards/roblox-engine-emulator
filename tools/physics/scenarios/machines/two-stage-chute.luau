-- physics: frames=300 context=server tags=conveyor,gravity,transfer chaotic studio-version=0.747
-- A high belt drops parcels onto a lower belt moving across it, which feeds a collector.

game:GetService("Players").CharacterAutoLoads = false

local V = Vector3.new
local CF = CFrame.new

local function block(name, size, cf, anchored)
	return PH.part({ Name = name, Size = size, CFrame = cf, Anchored = anchored or false })
end

local function arrivals(sensor, cargo)
	local seen = {}
	PH.watch(sensor.Touched, "arrival", function(other)
		if cargo[other] then seen[other] = true end
		return other.Name
	end)
	return function()
		local count = 0
		for _ in seen do count += 1 end
		return count
	end
end

local upper = block("UpperBelt", V(15, 1, 4), CF(-6, 8, 0), true)
upper.AssemblyLinearVelocity = V(12, 0, 0)
local lower = block("LowerBelt", V(8, 1, 18), CF(4, 3, 6), true)
lower.AssemblyLinearVelocity = V(0, 0, 15)
block("Guide", V(0.6, 5, 18), CF(8, 4, 6), true)
local bin = block("Collector", V(12, 1, 14), CF(4, -0.5, 21), true)
local cargo, all = {}, {}
for i = 1, 4 do
	local obj = block("Parcel" .. i, V(1.5, 1.5, 1.5), CF(-12 + 2.9 * i, 9.25, 0))
	cargo[i], all[obj] = obj, true
end
local received = arrivals(bin, all)
PH.trace(cargo[1], "tail")
PH.trace(cargo[4], "lead")

PH.at(300, function()
	PH.note("delivered", received())
end)
PH.run(300)
