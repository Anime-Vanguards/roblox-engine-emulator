-- physics: frames=150 context=server tags=line-force,movers,inverse-square
-- Two floating balls are pulled toward anchored targets by LineForce with InverseSquareLaw, one capped by MaxForce 30 and one uncapped.
local V = Vector3.new

workspace.Gravity = 0
for i, cap in { 30, math.huge } do
	local z = -6 + 12 * (i - 1)
	local target = PH.part({ Name = "Target" .. i, Size = V(1, 1, 1), Position = V(10, 30, z), Anchored = true, CanCollide = false })
	local ball = PH.part({ Name = "Ball" .. i, Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Position = V(0, 30, z), CanCollide = false })
	local a0 = Instance.new("Attachment", ball)
	local a1 = Instance.new("Attachment", target)
	local force = Instance.new("LineForce")
	force.Attachment0, force.Attachment1 = a0, a1
	force.InverseSquareLaw = true
	force.Magnitude = 800
	force.MaxForce = cap
	force.ApplyAtCenterOfMass = true
	force.Parent = ball
	PH.trace(ball)
end

PH.run()
