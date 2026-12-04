-- physics: frames=150 context=server tags=universal,limits,restitution,constraint-props
-- Two pendulums on universal joints limited to MaxAngle 30, with limit Restitution 0.5 and 0, released from 70 degrees.
local V = Vector3.new

local function attach(part, cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = part
	return a
end

local down = CFrame.Angles(0, 0, -math.pi / 2)
local tilt = CFrame.Angles(math.rad(50), 0, math.rad(50))
for i, restitution in { 0.5, 0 } do
	local z = -6 + 12 * (i - 1)
	local hook = PH.part({ Name = "Hook" .. i, Size = V(1, 1, 1), Position = V(0, 20, z), Anchored = true, CanCollide = false })
	local bob = PH.part({ Name = "Bob" .. i, Size = V(0.5, 5, 0.5), CFrame = CFrame.new(0, 20, z) * tilt * CFrame.new(0, -2.5, 0), CanCollide = false })
	local joint = Instance.new("UniversalConstraint")
	joint.Attachment0 = attach(hook, down)
	joint.Attachment1 = attach(bob, CFrame.new(0, 2.5, 0) * down)
	joint.LimitsEnabled = true
	joint.MaxAngle = 30
	joint.Restitution = restitution
	joint.Parent = hook
	PH.trace(bob)
end

PH.run()
