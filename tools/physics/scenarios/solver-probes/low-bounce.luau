-- physics: frames=12 context=server tags=contact,restitution,solver-probe studio-version=0.747
-- Balls resting on an inelastic floor get a downward velocity of 0.5 to 3 studs/s at frame 3 (elasticity 0.5 and 1,
-- weight 100). Nextgen bounces by its restitution rule above a low-speed cutoff (no bounce at or below 1 stud/s on
-- 240 Hz steps, a bounce at 1.5).
workspace.Gravity = 196.2
local writes = {}
local i = 0
for _, e in { 0.5, 1 } do
	for _, speed in { 0.5, 1, 1.25, 1.5, 2, 3 } do
		i += 1
		local x = i * 6
		PH.part({ Anchored = true, Size = Vector3.new(4, 2, 4), Position = Vector3.new(x, -1, 0), CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0, 1, 1) })
		local ball = PH.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Position = Vector3.new(x, 1, 0), CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, e, 1, 100) })
		PH.trace(ball, "e" .. e .. "-v" .. speed)
		writes[#writes + 1] = function() ball.AssemblyLinearVelocity = Vector3.new(0, -speed, 0) end
	end
end
PH.at(3, function() for _, write in writes do write() end end)
PH.run(12)
