-- physics: frames=28 context=server tags=ragdoll,joint,control
-- One hip and one limited knee receive the torso impulse with the stairs and other limbs removed.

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

local torso = block("Torso", 0, 15, 0, V(1.2, 2, 1))
local thigh = block("Thigh", 0, 13.4, -0.3, V(0.65, 1.2, 0.52))
local shin = block("LeftShin", 0, 12.2, -0.3, V(0.6, 1.2, 0.5))
joint("BallSocketConstraint", torso, thigh, V(0, -1, -0.3), V(0, 0.6, 0))
local knee = hinge(thigh, shin, V(0, -0.6, 0), V(0, 0.6, 0))
knee.LimitsEnabled = true
knee.LowerAngle = -70
knee.UpperAngle = 5
torso.AssemblyLinearVelocity = V(16, 0, 0)
PH.trace(torso)
PH.trace(shin)
PH.run()
