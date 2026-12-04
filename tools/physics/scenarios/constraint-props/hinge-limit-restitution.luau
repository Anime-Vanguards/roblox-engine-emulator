-- physics: frames=150 context=server tags=hinge,limits,restitution,constraint-props
-- Two arms fall from horizontal on hinges limited to -30..30 degrees, with limit Restitution 0.8 and 0.
local V = Vector3.new

local function attach(part, cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = part
	return a
end

local axis = CFrame.Angles(0, math.pi / 2, 0)
for i, restitution in { 0.8, 0 } do
	local z = -6 + 12 * (i - 1)
	local pin = PH.part({ Name = "Pin" .. i, Size = V(1, 1, 1), Position = V(0, 20, z), Anchored = true, CanCollide = false })
	local arm = PH.part({ Name = "Arm" .. i, Size = V(6, 0.5, 0.5), Position = V(3, 20, z), CanCollide = false })
	local hinge = Instance.new("HingeConstraint")
	hinge.Attachment0 = attach(pin, axis)
	hinge.Attachment1 = attach(arm, CFrame.new(-3, 0, 0) * axis)
	hinge.LimitsEnabled = true
	hinge.LowerAngle = -30
	hinge.UpperAngle = 30
	hinge.Restitution = restitution
	hinge.Parent = pin
	PH.trace(arm)
end

PH.run()
