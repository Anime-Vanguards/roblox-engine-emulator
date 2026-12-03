-- physics: frames=100 context=server tags=bridge,hinge,rope,control
-- A rolling rider crosses one hinged deck panel whose end hanger releases at PH43.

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
local approach = block("Approach", -7, 6, 0, V(12, 0.45, 4), true)
local panel = block("Panel", 0, 6, 0, V(1.96, 0.45, 4))
block("Exit", 7, 6, 0, V(12, 0.45, 4), true)
hinge(approach, panel, V(6, 0, 0), V(-1, 0, 0))
local anchor = block("Anchor", 0.9, 8.5, 0, Vector3.one * 0.2, true)
anchor.CanCollide = false
local hanger = joint("RopeConstraint", anchor, panel, Vector3.zero, V(0.9, 0, 0))
hanger.Length = 2.5
local rider = ball("Rider", -9, 7.3, 0, 2)
rider.AssemblyLinearVelocity = V(17, 0, 0)
PH.trace(panel)
PH.trace(rider)
PH.at(43, function() hanger:Destroy() end)
PH.run()
