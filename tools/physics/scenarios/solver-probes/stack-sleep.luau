-- physics: frames=60 context=server tags=contact,stacking,sleep,solver-probe studio-version=0.747
-- Two-box stacks with top/bottom density ratios 1, 10 and 100. Nextgen reports a creep velocity that grows with the
-- load (to 0.66 studs/s), but the position stage cancels most of the motion and every stack sleeps about 0.5 s in:
-- sleep looks at the per-step displacement, not the reported velocity.
workspace.Gravity = 196.2
for i, ratio in { 1, 10, 100 } do
	local x = (i - 2) * 12
	PH.part({ Anchored = true, Size = Vector3.new(8, 2, 8), Position = Vector3.new(x, -1, 0) })
	PH.trace(PH.part({ Size = Vector3.new(2, 2, 2), Position = Vector3.new(x, 1, 0), CustomPhysicalProperties = PhysicalProperties.new(1, 0.5, 0, 1, 1) }), "r" .. ratio .. "-low")
	PH.trace(PH.part({ Size = Vector3.new(2, 2, 2), Position = Vector3.new(x, 3, 0), CustomPhysicalProperties = PhysicalProperties.new(ratio, 0.5, 0, 1, 1) }), "r" .. ratio .. "-up")
end
for f = 1, 60 do
	PH.at(f, function() PH.note("awake", workspace:GetNumAwakeParts()) end)
end
PH.run(60)
