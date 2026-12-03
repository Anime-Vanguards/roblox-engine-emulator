-- physics: frames=78 context=server tags=hinge,limit,load
-- A pivoted scale hits its angular stop after a 1000:1 pair of sliding weights is disturbed.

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

local pin = block("Pivot", 0, 12, 0, Vector3.one, true)
pin.CanCollide = false
local beam = block("Beam", 0, 12, 0, V(12, 0.5, 3))
local axle = joint("HingeConstraint", pin, beam, Vector3.zero, Vector3.zero)
axle.Attachment0.Orientation = V(0, 90, 0)
axle.Attachment1.Orientation = V(0, 90, 0)
axle.LimitsEnabled = true
axle.LowerAngle = -18
axle.UpperAngle = 18
PH.trace(beam)
for _, side in { -1, 1 } do
	local weight = block("Weight" .. side, side * 4, 12.8, 0, Vector3.one)
	weight.CustomPhysicalProperties = PhysicalProperties.new(if side > 0 then 100 else 0.1, 0.5, 0)
	PH.trace(weight)
	if side > 0 then
		PH.at(12, function() weight:ApplyImpulse(V(0, -6, 0) * weight.AssemblyMass) end)
	end
end
PH.run()
