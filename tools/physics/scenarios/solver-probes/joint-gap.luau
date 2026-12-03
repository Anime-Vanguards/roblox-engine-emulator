-- physics: frames=12 context=server tags=constraints,ballsocket,position,solver-probe studio-version=0.747
-- Zero gravity. Pairs of free unit cubes joined by ball sockets whose attachments start 0.001 to 1 stud apart. Nextgen
-- closes the gap only in the position stage (capped at 0.3 per step), and a gap of 0.001 to 0.03 does not hold a
-- faster step rate.
workspace.Gravity = 0
local i = 0
for _, gap in { 0.001, 0.01, 0.03, 0.1, 0.3, 1 } do
	i += 1
	local z = i * 4
	local a = PH.part({ CanCollide = false, Size = Vector3.one, Position = Vector3.new(0, 0, z) })
	local b = PH.part({ CanCollide = false, Size = Vector3.one, Position = Vector3.new(1 + gap, 0, z) })
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0.5, 0, 0)
	a0.Parent = a
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(-0.5, 0, 0)
	a1.Parent = b
	local c = Instance.new("BallSocketConstraint")
	c.Attachment0, c.Attachment1 = a0, a1
	c.Parent = b
	PH.trace(a, "gap" .. gap .. "-a")
	PH.trace(b, "gap" .. gap .. "-b")
end
PH.run(12)
