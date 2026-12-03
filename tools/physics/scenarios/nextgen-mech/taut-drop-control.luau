-- physics: frames=24 context=server tags=rope,load
-- A unit payload hangs exactly one rope length below a fixed point at the first gravity step.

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

local anchor = block("Anchor", 0, 20, 0, Vector3.one, true)
local load = block("Load", 0, 16, 0, Vector3.one)
local rope = joint("RopeConstraint", anchor, load, Vector3.zero, Vector3.zero)
rope.Length = 4
PH.trace(load)
PH.run()
