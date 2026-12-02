-- physics: frames=5 context=client tags=assembly,filters studio-version=0.747
workspace.Gravity = 0
local base = Vector3.new(0, 120, 0)
local fixed = PH.part({ Name = "Fixed", Size = Vector3.one, Anchored = true, Position = base })
local attached = PH.part({ Name = "Attached", Size = Vector3.one, Position = base + Vector3.new(0, 3, 0) })
local free = PH.part({ Name = "Free", Size = Vector3.new(2, 4, 6), CanCollide = false, Position = base + Vector3.new(12, 0, 0),
	CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0) })
local joint = Instance.new("WeldConstraint")
joint.Part0, joint.Part1, joint.Parent = fixed, attached, fixed
local nc = Instance.new("NoCollisionConstraint")
nc.Part0, nc.Part1, nc.Parent = fixed, free, workspace
for _, key in { "Active", "Enabled", "Part0", "Part1" } do
	local ok, value = pcall(function() return nc[key] end)
	PH.note("constraint-" .. key, if ok then tostring(value) else "unavailable")
end
local v, w, a = Vector3.new(1, 2, 3), Vector3.new(2, -1, 3), Vector3.new(-2, 4, 0.5)
free.AssemblyLinearVelocity, free.AssemblyAngularVelocity = v, w
PH.at(1, function()
	for _, p in { fixed, attached, free } do
		PH.note(p.Name .. "-grounded", p:IsGrounded())
		PH.note(p.Name .. "-velocity", p:GetVelocityAtPosition(p.Position + Vector3.new(1, 2, 4)))
	end
	local torque = free:AngularAccelerationToTorque(a, w)
	PH.note("torque-default", free:AngularAccelerationToTorque(a))
	PH.note("torque-spin", torque)
	PH.note("acceleration", free:TorqueToAngularAcceleration(torque, w))
	PH.note("same-assembly", fixed:CanCollideWith(attached))
	free.CanCollide = true
	PH.note("enabled", fixed:CanCollideWith(free))
	nc.Enabled = false
	PH.note("disabled", fixed:CanCollideWith(free))
end)
PH.trace(fixed)
PH.run()
