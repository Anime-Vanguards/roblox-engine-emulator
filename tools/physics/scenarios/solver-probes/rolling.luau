-- physics: frames=120 context=server tags=contact,friction,rolling,solver-probe studio-version=0.747
-- 2-stud balls launched at 20 studs/s on floors of friction 0.5 and 0.2. Nextgen slips at mu g per second while spin
-- grows 2.5 times as fast, rolls at about 5/7 of the launch speed, then keeps losing 1.6-2.5 %/s with a growing reverse slip.
workspace.Gravity = 196.2
local balls = {}
for i, mu in { 0.5, 0.2 } do
	local z = (i - 1.5) * 20
	local material = PhysicalProperties.new(1, mu, 0, 1, 1)
	PH.part({ Anchored = true, Size = Vector3.new(800, 2, 10), Position = Vector3.new(300, -1, z), CustomPhysicalProperties = material })
	local ball = PH.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Position = Vector3.new(0, 1, z), CustomPhysicalProperties = material })
	PH.trace(ball, "mu" .. mu)
	balls[i] = ball
end
PH.at(3, function() for _, ball in balls do ball.AssemblyLinearVelocity = Vector3.new(20, 0, 0) end end)
PH.run(120)
