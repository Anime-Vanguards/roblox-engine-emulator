-- physics: frames=30 context=server tags=constraints,ballsocket,position-stage,solver-probe studio-version=0.747
-- Free pairs joined by a BallSocketConstraint whose attachments start apart, in zero gravity. Nextgen removes the gap in
-- the position stage only (no velocity is left) and splits the move by mass^0.3, not by mass.
workspace.Gravity = 0
local cases = { { 0.2, 1 }, { 0.5, 1 }, { 2, 1 }, { 0.5, 8 }, { 0.5, 100 } }
for i, case in cases do
	local y = 50 + i * 6
	local a = PH.part({ CanCollide = false, Size = Vector3.one, Position = Vector3.new(0, y, 0), CustomPhysicalProperties = PhysicalProperties.new(case[2], 0.3, 0, 1, 1) })
	local b = PH.part({ CanCollide = false, Size = Vector3.one, Position = Vector3.new(1 + case[1], y, 0), CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0, 1, 1) })
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0.5, 0, 0)
	a0.Parent = a
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(-0.5, 0, 0)
	a1.Parent = b
	local joint = Instance.new("BallSocketConstraint")
	joint.Attachment0, joint.Attachment1 = a0, a1
	joint.Parent = b
	local label = "gap" .. case[1] .. "-d" .. case[2]
	PH.trace(a, label .. "-a")
	PH.trace(b, label .. "-b")
end
PH.run(30)
