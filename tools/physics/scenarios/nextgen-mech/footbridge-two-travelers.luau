-- physics: frames=135 context=server tags=bridge,hinge,contact
-- Two travelers cross opposite lanes of the same flexible bridge.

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

local count = 20
local previous = block("West", -count - 1, 12, 0, V(2, 0.5, 6), true)
for i = 1, count + 1 do
	local x = -count + 2 * i - 1
	local deck = block("Plank" .. i, x, 12, 0, V(1.96, 0.5, 6), i > count)
	local hinge = joint("HingeConstraint", previous, deck, V(1, 0, 0), V(-1, 0, 0))
	hinge.Attachment0.Orientation = V(0, 90, 0)
	hinge.Attachment1.Orientation = V(0, 90, 0)
	if i == count / 2 then
		PH.trace(deck)
	end
	if i == count / 4 then PH.trace(deck) end
	previous = deck
end
for _, sign in { -1, 1 } do
	local ball = block("Traveler" .. sign, sign * 15, 15, sign, Vector3.one * 1.5)
	ball.Shape = Enum.PartType.Ball
	ball.AssemblyLinearVelocity = V(-sign * 18, 0, 0)
	PH.trace(ball)
end
PH.run()
