-- physics: frames=320 context=server tags=collision,conveyor,traffic perf chaotic studio-version=0.747
-- Two belts direct 72 blocks across the same landing area from perpendicular directions.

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

local east = block("East", V(30, 1, 11), CF(-17, 7, 0), true)
local north = block("North", V(11, 1, 30), CF(5, 4, -17), true)
east.AssemblyLinearVelocity = V(21, 0, 0)
north.AssemblyLinearVelocity = V(0, 0, 20)
local landing = block("Landing", V(40, 1, 40), CF(11, -0.5, 11), true)
local all = {}
for i = 0, 35 do
	local d, across = -29 + math.floor(i / 4) * 2.6, (i % 4 - 1.5) * 2.2
	local a = block("East" .. i, V(1.4, 1.4, 1.4), CF(d, 8.22, across))
	local b = block("North" .. i, V(1.4, 1.4, 1.4), CF(5 + across, 5.23, d))
	all[a], all[b] = true, true
	if i == 17 then PH.trace(a, "east") PH.trace(b, "north") end
end
local received = arrivals(landing, all)

PH.at(320, function()
	PH.note("landed", received())
end)
PH.run(320)
