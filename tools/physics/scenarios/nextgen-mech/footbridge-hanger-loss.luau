-- physics: frames=96 context=server tags=bridge,hinge,contact
-- One of two central roof hangers releases under an off-center load, twisting the articulated deck.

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

local count = 12
local previous = block("West", -count - 1, 12, 0, V(2, 0.5, 6), true)
local hanger
for i = 1, count + 1 do
	local x = -count + 2 * i - 1
	local deck = block("Plank" .. i, x, 12, 0, V(1.96, 0.5, 6), i > count)
	local hinge = joint("HingeConstraint", previous, deck, V(1, 0, 0), V(-1, 0, 0))
	hinge.Attachment0.Orientation = V(0, 90, 0)
	hinge.Attachment1.Orientation = V(0, 90, 0)
	if i == count / 2 then
		PH.trace(deck)
		for _, z in { -2.5, 2.5 } do
			local roof = block("Roof", x, 20, z, Vector3.one, true)
			local rope = joint("RopeConstraint", roof, deck, Vector3.zero, V(0, 0, z))
			rope.Length = 8
			if z > 0 then hanger = rope end
		end
	end
	if i == count / 4 then PH.trace(deck) end
	previous = deck
end
local load = block("Load", 0, 15, 1, V(2, 2, 2))
PH.trace(load)
PH.at(35, function() hanger.Enabled = false end)
PH.run()
