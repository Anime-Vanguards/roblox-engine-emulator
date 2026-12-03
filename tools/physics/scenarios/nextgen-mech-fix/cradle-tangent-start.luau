-- physics: frames=16 context=server tags=cradle,rope,control
-- One bob starts directly below its pin with a sideways velocity along the tangent.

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

local anchor = block("Anchor", 0, 15, 0, Vector3.one * 0.2, true)
local bob = ball("Bob", 0, 8, 0, 2)
local rope = joint("RopeConstraint", anchor, bob, Vector3.zero, Vector3.zero)
rope.Length = 7
bob.AssemblyLinearVelocity = V(12, 0, 0)
PH.trace(bob)
PH.run()
