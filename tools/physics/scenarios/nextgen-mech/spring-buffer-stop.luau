-- physics: frames=96 context=server tags=game,rod,spring
-- Two coupled carts roll into a guided spring buffer. The buffer must catch both carts before returning.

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

workspace.Gravity = 0
local fixed = block("End", 8, 10, 0, Vector3.one, true)
local stop = block("Buffer", 4, 10, 0, V(1, 3, 3))
joint("PrismaticConstraint", fixed, stop, V(-4, 0, 0), Vector3.zero)
local spring = joint("SpringConstraint", fixed, stop, Vector3.zero, Vector3.zero)
spring.FreeLength = 4
spring.Stiffness = 180
spring.Damping = 6
local front = block("Front", -1, 10, 0, Vector3.one * 2)
local rear = block("Rear", -4, 10, 0, Vector3.one * 2)
local drawbar = joint("RodConstraint", front, rear, Vector3.zero, Vector3.zero)
drawbar.Length = 3
front.AssemblyLinearVelocity = V(15, 0, 0)
rear.AssemblyLinearVelocity = V(15, 0, 0)
PH.trace(stop)
PH.trace(front)
PH.trace(rear)
PH.run()
