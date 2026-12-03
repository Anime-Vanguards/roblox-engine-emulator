-- physics: frames=120 context=server tags=game,wave,contact,chaotic
-- Three scripted arcade tokens cross a belt of moving target pieces at staggered times.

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
local belt = block("Lane", 0, 1, 0, V(5, 0.6, 36), true)
belt.AssemblyLinearVelocity = V(0, 0, 6)
for i = 1, 5 do
	local target = block("Target" .. i, 0, 2.4, (i - 4) * 3, V(1.2, 2.2, 1.2))
	PH.trace(target)
end
for i, tick in {8, 40, 75} do
	local puck = ball("Token" .. i, -3.2, 2.15, 2, 1.5)
	puck.Anchored = true
	puck.CanCollide = false
	PH.at(tick, function()
		puck.Anchored = false
		puck.CanCollide = true
		puck.AssemblyLinearVelocity = V(17, 4, 0)
	end)
	PH.trace(puck)
end
PH.run()
