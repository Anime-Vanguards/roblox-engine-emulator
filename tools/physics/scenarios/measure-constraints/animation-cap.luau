-- physics: frames=40 context=server tags=measurement,animationconstraint,caps studio-version=0.749
-- Non-kinematic AnimationConstraints whose MaxForce and MaxTorque bind: each arm pulls a free 2x2x2 cube (Attachment1)
-- toward an anchored reference's attachment (Attachment0), 2 studs away and turned 30 degrees, so the linear and angular
-- caps bind on the first solves and (for the "edge" arm) let go as the cube closes in. The zero arms set one cap to 0.
-- The "pair" arm pulls two free cubes of different density at each other. Gravity is off and nothing collides, so each
-- arm is its own island of the AnimationConstraint's rows alone.
local group = Instance.new("Folder", workspace)
local oldGravity = workspace.Gravity
workspace.Gravity = 0
local function body(label, pose, anchored, density)
	local p = PH.part({
		Name = label,
		Size = Vector3.new(2, 2, 2),
		CFrame = pose,
		Anchored = anchored,
		CanCollide = false,
		CanTouch = false,
		CustomPhysicalProperties = PhysicalProperties.new(density, 0, 0),
	}, group)
	if not anchored then
		p:SetNetworkOwner(nil)
		assert(p:GetNetworkOwner() == nil)
		PH.trace(p, label)
	end
	return p
end
-- label, MaxForce, MaxTorque, reference anchored, cube density
for i, t in {
	{ "force", 2, 10000, true, 1 },
	{ "torque", 10000, 1, true, 1 },
	{ "both", 2, 1, true, 1 },
	{ "edge", 200, 60, true, 1 },
	{ "torque.zero", 10000, 0, true, 1 },
	{ "force.zero", 0, 10000, true, 1 },
	{ "pair", 3, 2, false, 2 },
} do
	local label = "cap." .. t[1]
	local origin = CFrame.new(i * 12, 64, 0)
	local base = body(label .. ".ref", origin, t[4], 1)
	local part = body(label, origin * CFrame.new(2, 0, 0) * CFrame.Angles(math.rad(30), 0, 0), false, t[5])
	local c = Instance.new("AnimationConstraint")
	c.Attachment0 = Instance.new("Attachment", base)
	c.Attachment1 = Instance.new("Attachment", part)
	c.MaxForce, c.MaxTorque = t[2], t[3]
	c.Parent = part
	PH.at(1, function()
		PH.note(label .. ".props", string.format("%s %.9g %.9g %.9g %.9g %.9g %.9g", tostring(c.IsKinematic), c.LinearStrength,
			c.AngularStrength, c.LinearDamping, c.AngularDamping, c.MaxForce, c.MaxTorque))
	end)
end
PH.run(40)
group:Destroy()
workspace.Gravity = oldGravity
