-- physics: frames=60 context=server tags=constraints,spring,solver-probe studio-version=0.747
-- 1-stud balls (density 0.7) on SpringConstraints of stiffness 100, 1e4 and 1e6, free length 5, no damping, stretched
-- by 1 in zero gravity. Nextgen matches backward Euler with the given stiffness.
workspace.Gravity = 0
for i, k in { 100, 1e4, 1e6 } do
	local x = (i - 2) * 10
	local top = PH.part({ Anchored = true, CanCollide = false, Size = Vector3.one, Position = Vector3.new(x, 100, 0) })
	local ball = PH.part({ Shape = Enum.PartType.Ball, CanCollide = false, Size = Vector3.one, Position = Vector3.new(x, 94, 0) })
	local a0 = Instance.new("Attachment")
	a0.Parent = top
	local a1 = Instance.new("Attachment")
	a1.Parent = ball
	local spring = Instance.new("SpringConstraint")
	spring.Attachment0, spring.Attachment1 = a0, a1
	spring.FreeLength, spring.Stiffness, spring.Damping = 5, k, 0
	spring.Parent = ball
	PH.trace(ball, "k" .. k)
end
PH.run(60)
