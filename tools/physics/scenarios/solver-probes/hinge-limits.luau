-- physics: frames=60 context=server tags=constraints,hinge,limits,solver-probe studio-version=0.747
-- Horizontal 4-stud planks on hinges with limits of +-30 degrees, limit restitution 0 and 0.5, released under gravity.
-- Nextgen: the plank rests 0.87 degrees past the limit with restitution 0 and 0.13 degrees past with 0.5.
workspace.Gravity = 196.2
for i, restitution in { 0, 0.5 } do
	local z = (i - 1.5) * 10
	local base = PH.part({ Anchored = true, CanCollide = false, Size = Vector3.one, Position = Vector3.new(0, 1, z) })
	local plank = PH.part({ CanCollide = false, Size = Vector3.new(4, 1, 1), Position = Vector3.new(2.5, 1, z) })
	local a0 = Instance.new("Attachment")
	a0.Position, a0.Axis, a0.SecondaryAxis = Vector3.new(0.5, 0, 0), Vector3.new(0, 0, 1), Vector3.new(1, 0, 0)
	a0.Parent = base
	local a1 = Instance.new("Attachment")
	a1.Position, a1.Axis, a1.SecondaryAxis = Vector3.new(-2, 0, 0), Vector3.new(0, 0, 1), Vector3.new(1, 0, 0)
	a1.Parent = plank
	local hinge = Instance.new("HingeConstraint")
	hinge.Attachment0, hinge.Attachment1 = a0, a1
	hinge.LimitsEnabled, hinge.LowerAngle, hinge.UpperAngle, hinge.Restitution = true, -30, 30, restitution
	hinge.Parent = plank
	PH.trace(plank, "limit-r" .. restitution)
end
PH.run(60)
