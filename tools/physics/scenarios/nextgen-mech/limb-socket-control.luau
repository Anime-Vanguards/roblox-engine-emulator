-- physics: frames=48 context=server tags=ragdoll,socket
-- A single limb follows a moving torso through an offset shoulder attachment in free flight.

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

local chest = block("Chest", 0, 18, 0, V(1, 2, 1.8))
local limb = block("Arm", 0, 18, 1.3, V(0.6, 1.8, 0.7))
local socket = joint("BallSocketConstraint", chest, limb, V(0, 0.9, 1.3), V(0, 0.9, 0))
socket.LimitsEnabled = true
socket.UpperAngle = 55
PH.trace(chest)
PH.trace(limb)
PH.at(2, function() chest:ApplyImpulse(V(18, 0, 0) * chest.AssemblyMass) end)
PH.run()
