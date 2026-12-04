-- physics: frames=40 context=server tags=rope,bridge,cable,taut,light-carrier
-- An anchored hook holds a 0.45-stud cable cube on an exactly taut rope, and the cube holds a 1.96x0.45x4 deck on a second exactly taut rope; all non-colliding. Probes how hard a light carrier catches a heavy load in the first steps.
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

local hook = PH.part({ Name = "Hook", Size = V(0.2, 0.2, 0.2), Position = V(0, 20, 0), Anchored = true, CanCollide = false })
local cable = PH.part({ Name = "Cable", Size = V(0.45, 0.45, 0.45), Position = V(0, 17, 0), CanCollide = false })
local deck = PH.part({ Name = "Deck", Size = V(1.96, 0.45, 4), Position = V(0, 14, 0), CanCollide = false })
local upper, lower = rope(hook, cable), rope(cable, deck)
PH.trace(cable)
PH.trace(deck)
for f = 1, 6 do
	PH.at(f, function()
		PH.note("upper-f" .. f, current(upper))
		PH.note("lower-f" .. f, current(lower))
	end)
end

PH.run()
