-- physics: frames=125 context=server tags=cradle,rope,contact,chaotic
-- A heavier center bob interrupts the pulse in a seven-bob cradle.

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

local function ball(name, x, y, z, diameter)
	local p = block(name, x, y, z, Vector3.one * diameter)
	p.Shape = Enum.PartType.Ball
	return p
end

local count = 7
for i = 1, count do
	local x = 2 * (i - 1)
	local angle = if i <= 1 then -0.65 else 0
	local bob = ball("Bob" .. i, x + 7 * math.sin(angle), 15 - 7 * math.cos(angle), 0, 2)
	bob.CustomPhysicalProperties = PhysicalProperties.new(if i == 4 then 3 else 1, 0, 0.95)
	for _, z in { -0.6, 0.6 } do
		local pin = block("Hanger", x, 15, z, Vector3.one * 0.2, true)
		local rope = joint("RopeConstraint", pin, bob, Vector3.zero, V(0, 0, z))
		rope.Length = 7
	end
	if i == 1 or i == 4 or i == count then PH.trace(bob) end
end
PH.run()
