-- physics: frames=40 context=server tags=contact,penetration,solver-probe studio-version=0.747
-- Bodies created overlapping a floor. Under nextgen the position stage removes, per solver step, a fixed share of
-- (depth - 0.05) * 10 / 100; the share depends on the body's mass and shape. Depth 0.03 stays inside the 0.05 allowance.
workspace.Gravity = 196.2
PH.part({ Anchored = true, Size = Vector3.new(80, 2, 20), Position = Vector3.new(0, -1, 0) })
local cases = {
	{ "box-m0.8-p0.3", Enum.PartType.Block, 0.1, 0.3 },
	{ "box-m8-p0.3", Enum.PartType.Block, 1, 0.3 },
	{ "box-m80-p0.3", Enum.PartType.Block, 10, 0.3 },
	{ "box-m8-p0.5", Enum.PartType.Block, 1, 0.5 },
	{ "ball-p0.3", Enum.PartType.Ball, 1, 0.3 },
	{ "ball-p0.08", Enum.PartType.Ball, 1, 0.08 },
	{ "ball-p0.03", Enum.PartType.Ball, 1, 0.03 },
}
for i, case in cases do
	local p = PH.part({ Shape = case[2], Size = Vector3.new(2, 2, 2), Position = Vector3.new(-35 + i * 8, 1 - case[4], 0), CustomPhysicalProperties = PhysicalProperties.new(case[3], 0.5, 0, 1, 1) })
	PH.trace(p, case[1])
end
PH.run(40)
