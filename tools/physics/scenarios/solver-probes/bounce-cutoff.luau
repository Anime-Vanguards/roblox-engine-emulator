-- physics: frames=12 context=server tags=contact,restitution,solver-probe studio-version=0.747
-- Resting balls (elasticity 1 and 0.5, weight 100) get a downward velocity of 0.95 to 1.05 studs/s at frame 3. Nextgen
-- restitution applies only from an approach speed of 1 stud/s: 0.995 gives no bounce, 1.0 bounces by the rule.
workspace.Gravity = 196.2
local writes = {}
local i = 0
for _, e in { 1, 0.5 } do
	for _, speed in { 0.95, 0.99, 0.995, 1, 1.01, 1.05 } do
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
