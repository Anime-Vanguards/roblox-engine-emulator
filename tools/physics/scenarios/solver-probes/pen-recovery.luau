-- physics: frames=50 context=server tags=contact,penetration,position-stage,solver-probe studio-version=0.747
-- 2-stud boxes created 0.3 and 0.1 studs into their floors, and one held Anchored 0.3 into its floor until frame 10.
-- Nextgen recovers penetration only in the position stage: three passes in the creation frame, then about
-- 0.957 * 0.1 * (d - 0.05) per 60 Hz step toward 0.05 overlap, with no velocity left and no extra penalty for the late
-- release.
workspace.Gravity = 196.2
local held
for i, depth in { 0.3, 0.1, 0.3 } do
	local x = i * 6
	PH.part({ Anchored = true, Size = Vector3.new(4, 2, 4), Position = Vector3.new(x, -1, 0) })
	local box = PH.part({ Size = Vector3.new(2, 2, 2), Position = Vector3.new(x, 1 - depth, 0) })
	PH.trace(box, (i == 3 and "held" or "free") .. depth)
	if i == 3 then box.Anchored = true held = box end
end
PH.at(10, function() held.Anchored = false end)
PH.run(50)
