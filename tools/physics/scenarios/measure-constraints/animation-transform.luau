-- physics: frames=48 context=server tags=measurement,animationconstraint,transform studio-version=0.749
-- Non-kinematic AnimationConstraints with a Transform that is not the identity: where each one holds its free cube
-- (Attachment1) against an anchored reference (Attachment0) says how the solver composes Attachment0, Transform and
-- Attachment1. Arms: a Transform set before the constraint is parented, one written at frame 20, attachments offset and
-- turned (so a swapped or inverted product lands elsewhere), a two-body pair, and softer compliance (strength and
-- damping below 1, as fuzz-reduce-c1/r1121-noballast uses). Gravity is off and nothing collides.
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
local goal = CFrame.new(1, 0.5, -0.25) * CFrame.Angles(math.rad(20), math.rad(-10), math.rad(5))
-- label, Transform at birth, Transform written at frame 20, turned attachments, reference anchored, compliance
for i, t in {
	{ "birth", goal, nil, false, true, nil },
	{ "late", CFrame.identity, goal, false, true, nil },
	{ "attached", goal, nil, true, true, nil },
	{ "pair", goal, nil, true, false, nil },
	{ "soft", goal, nil, false, true, { 0.9, 0.5, 0.1, 0.5 } },
} do
	local label = "transform." .. t[1]
	local origin = CFrame.new(i * 12, 64, 0)
	local base = body(label .. ".ref", origin, t[5], 1)
	local part = body(label, origin * CFrame.new(0.5, 0, 0) * CFrame.Angles(0, math.rad(15), 0), false, 1)
	local a0 = Instance.new("Attachment", base)
	local a1 = Instance.new("Attachment", part)
	if t[4] then
		a0.Position, a0.Orientation = Vector3.new(0.5, -0.25, 0), Vector3.new(0, 40, 0)
		a1.Position, a1.Orientation = Vector3.new(-0.5, 0, 0.5), Vector3.new(-30, 0, 15)
	end
	local c = Instance.new("AnimationConstraint")
	c.Attachment0, c.Attachment1 = a0, a1
	c.Transform = t[2]
	if t[6] then
		c.LinearStrength, c.AngularStrength, c.LinearDamping, c.AngularDamping = table.unpack(t[6])
	end
	c.Parent = part
	if t[3] then
		PH.at(20, function() c.Transform = t[3] end)
	end
	for _, f in { 1, 19, 47 } do
		PH.at(f, function()
			local rel = a0.WorldCFrame:ToObjectSpace(a1.WorldCFrame)
			PH.note(label .. ".rel", string.format("%d %.6f %.6f %.6f %.6f %.6f %.6f", f, rel.X, rel.Y, rel.Z, rel:ToEulerAnglesXYZ()))
		end)
	end
end
PH.run(48)
group:Destroy()
workspace.Gravity = oldGravity
