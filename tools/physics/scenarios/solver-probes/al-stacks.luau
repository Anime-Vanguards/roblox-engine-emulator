-- physics: frames=30 context=server tags=contact,stacking,solver-probe studio-version=0.747
-- Two-box stacks created exactly touching, top/bottom density ratios 1, 10, 0.1 and 100, each on its own floor. Nextgen's
-- contact penalty is lagged on the previous step's force (rho h^2 = max(750 max(M g, |lambda_prev|) / 240^2, mu)), so the
-- heavy-on-top stacks change stiffness from their third step on.
workspace.Gravity = 196.2
for i, pair in { { 1, 1 }, { 1, 10 }, { 10, 1 }, { 1, 100 } } do
	local x = (i - 2.5) * 12
	PH.part({ Anchored = true, Size = Vector3.new(8, 2, 8), Position = Vector3.new(x, -1, 0) })
	PH.trace(PH.part({ Size = Vector3.new(2, 2, 2), Position = Vector3.new(x, 1, 0), CustomPhysicalProperties = PhysicalProperties.new(pair[1], 0.5, 0, 1, 1) }), "r" .. pair[2] / pair[1] .. "-low")
	PH.trace(PH.part({ Size = Vector3.new(2, 2, 2), Position = Vector3.new(x, 3, 0), CustomPhysicalProperties = PhysicalProperties.new(pair[2], 0.5, 0, 1, 1) }), "r" .. pair[2] / pair[1] .. "-up")
end
PH.run(30)
