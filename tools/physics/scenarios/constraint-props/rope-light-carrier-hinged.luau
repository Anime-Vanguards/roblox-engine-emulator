-- physics: frames=40 context=server tags=rope,bridge,cable,taut,light-carrier,hinge
-- Two rope-light-carrier rigs side by side whose decks are joined by a hinge along their shared edge, as neighbouring bridge decks are, so the cable cubes share an island with a hinge; all non-colliding.
local V = Vector3.new
local function current(r)
	local ok, v = pcall(function() return r.CurrentLength end)
	return ok and v or "unavailable"
end

local function rope(first, second)
	local a, b = Instance.new("Attachment", first), Instance.new("Attachment", second)
	local r = Instance.new("RopeConstraint")
	r.Attachment0, r.Attachment1 = a, b
	r.Length = (first.Position - second.Position).Magnitude
	r.Parent = first
	return r
end

local ropes, decks = {}, {}
for i, x in { -1, 1 } do
	local hook = PH.part({ Name = "Hook" .. i, Size = V(0.2, 0.2, 0.2), Position = V(x, 20, 0), Anchored = true, CanCollide = false })
	local cable = PH.part({ Name = "Cable" .. i, Size = V(0.45, 0.45, 0.45), Position = V(x, 17, 0), CanCollide = false })
	local deck = PH.part({ Name = "Deck" .. i, Size = V(1.96, 0.45, 4), Position = V(x, 14, 0), CanCollide = false })
	ropes[i] = { rope(hook, cable), rope(cable, deck) }
	decks[i] = deck
	PH.trace(cable)
	PH.trace(deck)
end
local a, b = Instance.new("Attachment", decks[1]), Instance.new("Attachment", decks[2])
a.Position, b.Position = V(1, 0, 0), V(-1, 0, 0)
a.Orientation, b.Orientation = V(0, 90, 0), V(0, 90, 0)
local pin = Instance.new("HingeConstraint")
pin.Attachment0, pin.Attachment1 = a, b
pin.Parent = decks[1]
for f = 1, 6 do
	PH.at(f, function()
		for i = 1, 2 do
			PH.note("upper" .. i .. "-f" .. f, current(ropes[i][1]))
			PH.note("lower" .. i .. "-f" .. f, current(ropes[i][2]))
		end
	end)
end

PH.run()
