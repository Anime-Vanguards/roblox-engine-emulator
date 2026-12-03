-- physics: frames=125 context=server tags=rope,cradle,control
-- One central rope supports the same isolated bob from the same release pose.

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

local angle = -0.65
local bob = ball("Bob1", 7 * math.sin(angle), 15 - 7 * math.cos(angle), 0, 2)
bob.CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0.95)
local pin = block("Hanger", 0, 15, 0, Vector3.one * 0.2, true)
local rope = joint("RopeConstraint", pin, bob, Vector3.zero, Vector3.zero)
rope.Length = 7
PH.trace(bob)
PH.run()
