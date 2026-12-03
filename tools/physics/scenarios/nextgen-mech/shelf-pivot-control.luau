-- physics: frames=48 context=server tags=hinge,gravity
-- One off-center shelf rotates freely about a fixed horizontal pivot under gravity.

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

local peg = block("Peg", -4, 16, 0, Vector3.one, true)
peg.CanCollide = false
local shelf = block("Shelf", 0, 16, 0, V(8, 0.5, 5))
local pin = joint("HingeConstraint", peg, shelf, Vector3.zero, V(-4, 0, 0))
pin.Attachment0.Orientation = V(0, 90, 0)
pin.Attachment1.Orientation = V(0, 90, 0)
PH.trace(shelf)
PH.run()
