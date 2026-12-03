-- physics: frames=60 context=server tags=contact,rest,sleep,solver-probe studio-version=0.747
-- Next Generation Physics Solver probe: bodies created exactly resting on a floor. Under nextgen each creeps into the
-- floor at (gravity * dt) * c/(1+c), c = 0.001001 (0.00327 stud/s at 60 Hz) until it sleeps; mass does not matter.
workspace.Gravity = 196.2
PH.part({ Anchored = true, Size = Vector3.new(60, 2, 20), Position = Vector3.new(0, -1, 0) })
for i, density in { 0.1, 1, 10 } do
	PH.trace(PH.part({ Size = Vector3.new(2, 2, 2), Position = Vector3.new(-15 + i * 6, 1, 0), CustomPhysicalProperties = PhysicalProperties.new(density, 0.5, 0, 1, 1) }), "box" .. i)
end
PH.trace(PH.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Position = Vector3.new(12, 1, 0) }), "ball")
for f = 1, 60 do
	PH.at(f, function() PH.note("awake", workspace:GetNumAwakeParts()) end)
end
PH.run(60)
