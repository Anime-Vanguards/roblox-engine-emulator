-- physics: frames=120 context=server tags=marble,gate,contact,chaotic
-- A delayed gate holds a three-marble queue at the lip of an upper track.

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

local function floor()
	return block("Floor", 0, -0.5, 0, V(140, 1, 100), true)
end

floor()
local function ramp(name, x, y, length, angle)
	local pose = CFrame.new(x, y, 0) * CFrame.Angles(0, 0, math.rad(angle))
	local bed = block(name, x, y, 0, V(length, 0.4, 3), true)
	bed.CFrame = pose
	for _, z in {-1.5, 1.5} do
		local rail = block("Rail", 0, 0, 0, V(length, 1.4, 0.2), true)
		rail.CFrame = pose * CFrame.new(0, 0.5, z)
	end
end
ramp("Upper", -3, 10, 14, -12)
ramp("Return", 0, 4, 16, 10)
block("Turn", 6.7, 7.3, 0, V(0.3, 5, 3), true)
local gate = block("Gate", 2.8, 9.5, 0, V(0.3, 2, 3), true)
gate.CanCollide = true
PH.at(65, function() gate.CanCollide = false end)
for i = 1, 3 do
	local x = -8 + (i - 1) * 1.4
	local p = ball("Marble" .. i, x, 11 - (x + 3) * math.tan(math.rad(12)), 0, 1.1)
	PH.trace(p)
end
PH.run()
