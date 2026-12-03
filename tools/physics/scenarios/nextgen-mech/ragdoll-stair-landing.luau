-- physics: frames=96 context=server tags=ragdoll,stairs,chaotic
-- A five-body articulated dummy falls shoulder-first onto a stair flight, then reaches a flat landing.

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

block("Landing", 8, 1, 0, V(40, 2, 12), true)
for i = 1, 6 do
	local height = 7 - i
	block("Step" .. i, 2 * i - 10, 2 + height / 2, 0, V(2, height, 10), true)
end
local chest = block("Chest", -8, 12, 0, V(1, 2, 1.8))
PH.trace(chest)
for _, side in { -1, 1 } do
	for _, upper in { false, true } do
		local y = if upper then 12 else 10
		local z = if upper then side * 1.3 else side * 0.46
		local limb = block((if upper then "Arm" else "Leg") .. side, -8, y, z, V(0.6, 1.8, 0.7))
		local socket = joint("BallSocketConstraint", chest, limb, V(0, y - 12 + 0.9, z), V(0, 0.9, 0))
		socket.LimitsEnabled = true
		socket.UpperAngle = 55
		if side > 0 then PH.trace(limb) end
	end
end
PH.at(2, function()
	chest:ApplyImpulse(V(18, 0, 0) * chest.AssemblyMass)
	chest:ApplyAngularImpulse(V(3, 0, 0) * chest.AssemblyMass)
end)
PH.run()
