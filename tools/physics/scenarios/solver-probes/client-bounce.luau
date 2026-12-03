-- physics: frames=90 context=client tags=contact,restitution,solver-probe studio-version=0.747
-- Client-role copy of solver-probes/bounce: the same scene simulated by a playing client.
-- Balls (elasticity weight 100) dropped on a floor of elasticity 0. Nextgen bounces at
-- e_combined * |v_start| * (1 - c') - c' * |v_start + g h|, c' = 0.001.
workspace.Gravity = 196.2
PH.part({ Anchored = true, Size = Vector3.new(90, 2, 20), Position = Vector3.new(0, -1, 0), CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0, 1, 1) })
local cases = { { 0, 5 }, { 0.25, 5 }, { 0.5, 5 }, { 0.75, 5 }, { 1, 5 }, { 0.5, 0.5 }, { 0.5, 0.1 }, { 0.5, 20 } }
for i, case in cases do
	PH.trace(PH.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Position = Vector3.new(-40 + i * 9, 1 + case[2], 0), CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, case[1], 1, 100) }), "e" .. case[1] .. "-h" .. case[2])
end
PH.run(90)
