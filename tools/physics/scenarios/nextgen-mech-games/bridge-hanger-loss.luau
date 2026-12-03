-- physics: frames=135 context=server tags=bridge,rope,load,chaotic
-- The two central hangers release while a ball crosses a suspended deck.

local V = Vector3.new

local function block(name, x, y, z, size, anchored)
	return PH.part({
		Name = name, Position = V(x, y, z), Size = size,
		Anchored = anchored or false,
	})
end

local function joint(kind, first, second, offset0, offset1)
	local a = Instance.new("Attachment", first)
	local b = Instance.new("Attachment", second)
	a.Position = offset0
	b.Position = offset1
	local constraint = Instance.new(kind)
	constraint.Attachment0 = a
	constraint.Attachment1 = b
	constraint.Parent = first
	return constraint
end

local function hinge(first, second, offset0, offset1)
	local pin = joint("HingeConstraint", first, second, offset0, offset1)
	pin.Attachment0.Orientation = V(0, 90, 0)
	pin.Attachment1.Orientation = V(0, 90, 0)
	return pin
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
local center = {}
local decks = {}
local previous = {}
for i = 0, 12 do
	local x = (i - 6) * 2
	local y = 8.5 + (i - 6) ^ 2 / 12
	local deck = block("Deck", x, 6, 0, V(1.96, 0.45, 4), i == 0 or i == 12)
	for _, side in {-1, 1} do
		local cable = block("Cable", x, y, side * 1.8, V(0.45, 0.45, 0.45), i == 0 or i == 12)
		cable.CanCollide = false
		if previous[side] then
			local rope = joint("RopeConstraint", previous[side], cable, Vector3.zero, Vector3.zero)
			rope.Length = (previous[side].Position - cable.Position).Magnitude
		end
		local hanger = joint("RopeConstraint", cable, deck, Vector3.zero, V(0, 0, side * 1.8))
		hanger.Length = y - 6
		if i == 6 then table.insert(center, hanger) end
		previous[side] = cable
	end
	if i > 0 then hinge(decks[i], deck, V(1, 0, 0), V(-1, 0, 0)) end
	decks[i + 1] = deck
	if i == 3 or i == 6 or i == 9 then PH.trace(deck, "Deck" .. i) end
end
local rider = ball("Rider", -11, 7.3, 0, 2)
rider.AssemblyLinearVelocity = V(17, 0, 0)
PH.trace(rider)
PH.at(43, function()
	for _, hanger in center do hanger:Destroy() end
end)
PH.run()
