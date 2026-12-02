-- physics: frames=420 context=server tags=pegs,marbles,bins chaotic studio-version=0.747
-- Twenty-four marbles bounce through staggered rows of pegs into five bins.

game:GetService("Players").CharacterAutoLoads = false

local V = Vector3.new
local CF = CFrame.new

local function block(name, size, cf, anchored)
	return PH.part({ Name = name, Size = size, CFrame = cf, Anchored = anchored or false })
end

local function ball(name, size, position, anchored)
	return PH.part({
		Name = name, Shape = Enum.PartType.Ball, Size = V(size, size, size),
		Position = position, Anchored = anchored or false,
	})
end

block("Tray", V(22, 1, 3), CF(0, -0.5, 0), true)
for _, s in { -1, 1 } do
	block("Side", V(0.5, 27, 3), CF(s * 10, 13, 0), true)
	block("Glass", V(21, 28, 0.3), CF(0, 13.5, s * 0.85), true)
end
for row = 1, 6 do
	for col = -4, 4 do
		local x = (col + (row % 2) / 2) * 2.2
		-- A marble must fit between an outer peg and the inside face of the glassed-in side wall.
		if math.abs(x) + 0.45 + 1.05 < 9.75 then ball("Peg", 0.9, V(x, 5 + row * 2.35, 0), true) end
	end
end
for _, x in { -6, -2, 2, 6 } do
	block("Divider", V(0.26, 4, 1.8), CF(x, 2, 0), true)
end
local balls = {}
for i = 1, 24 do
	local x = (i % 6 - 2.5) * 2.1 + PH.rng:NextNumber(-0.2, 0.2)
	local marble = ball("Marble" .. i, 1.05, V(x, 30 + 1.5 * i, 4), true)
	balls[i] = marble
	PH.at(3 + 7 * (i - 1), function()
		marble.Position = V(x, 22, 0)
		marble.Anchored = false
	end)
end
PH.trace(balls[1], "first")
PH.trace(balls[24], "last")
PH.watch(balls[1].Touched, "first-touch")

PH.at(420, function()
	local bins = { 0, 0, 0, 0, 0 }
	local captured, onBoard, highest = 0, 0, 0
	for _, b in balls do
		local p = b.Position
		highest = math.max(highest, p.Y)
		local inside = b.Parent ~= nil and math.abs(p.X) < 10 and math.abs(p.Z) < 1
		if inside and p.Y >= 0 and p.Y < 4 then
			local bin = math.clamp(math.floor((p.X + 10) / 4) + 1, 1, 5)
			bins[bin] += 1
			captured += 1
		elseif inside and p.Y >= 4 and p.Y <= 27.5 then
			onBoard += 1
		end
	end
	for i, count in bins do PH.note("bin-" .. i, count) end
	PH.note("captured", captured)
	PH.note("still-on-board", onBoard)
	PH.note("escaped", #balls - captured - onBoard)
	PH.note("highest-marble", highest)
end)
PH.run(420)
