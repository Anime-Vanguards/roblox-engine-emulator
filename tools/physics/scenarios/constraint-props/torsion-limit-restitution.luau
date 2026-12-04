-- physics: frames=150 context=server tags=torsion,limits,restitution,constraint-props
-- Two hinged arms on soft vertical-axis torsion springs are flicked at 6 rad/s into a 30-degree MaxAngle stop, with Restitution 0.7 and 0.
local V = Vector3.new

local function attach(part, cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = part
	return a
end

local up = CFrame.Angles(0, 0, math.pi / 2)
for i, restitution in { 0.7, 0 } do
	local z = -6 + 12 * (i - 1)
	local post = PH.part({ Name = "Post" .. i, Size = V(1, 1, 1), Position = V(0, 10, z), Anchored = true, CanCollide = false })
	local arm = PH.part({ Name = "Arm" .. i, Size = V(4, 0.5, 0.5), Position = V(2, 10, z), CanCollide = false })
	local spring = Instance.new("TorsionSpringConstraint")
	spring.Attachment0 = attach(post, up)
	spring.Attachment1 = attach(arm, CFrame.new(-2, 0, 0) * up)
	spring.Stiffness = 20
	spring.Damping = 0
	spring.LimitsEnabled = true
	spring.MaxAngle = 30
	spring.Restitution = restitution
	spring.Parent = post
	local hinge = Instance.new("HingeConstraint")
	hinge.Attachment0, hinge.Attachment1 = spring.Attachment0, spring.Attachment1
	hinge.Parent = post
	PH.trace(arm)
	PH.at(10, function() arm.AssemblyAngularVelocity = V(0, 6, 0) end)
end

PH.run()
