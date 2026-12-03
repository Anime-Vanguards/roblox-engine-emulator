-- physics: frames=104 context=server tags=pendulum,demolition,chaotic
-- A suspended ball enters two shallow walls in succession.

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

local function floor()
	return block("Floor", 0, -0.5, 0, V(140, 1, 100), true)
end

floor()
local anchor = block("Anchor", 0, 12, 0, Vector3.one, true)
local bob = ball("Bob", -8, 6, 0, 3)
bob.CustomPhysicalProperties = PhysicalProperties.new(4, 0.3, 0.1)
local rope = joint("RopeConstraint", anchor, bob, Vector3.zero, Vector3.zero)
rope.Length = 10
PH.trace(bob)
for wall = 1, 2 do
	for row = 1, 3 do
		for col = -1, 1 do
			local brick = block("Brick", 1.8 * wall, row - 0.5, 1.6 * col + (row % 2) * 0.35, V(0.7, 1, 1.55))
			if row == 2 and col == 0 then PH.trace(brick, "Wall" .. wall) end
		end
	end
end
PH.run()
