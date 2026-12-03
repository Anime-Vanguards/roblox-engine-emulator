-- physics: frames=120 context=server tags=contact,stacking,sleep,solver-probe studio-version=0.747
-- Stacks created exactly touching: 5 equal boxes, 5 boxes each 10x denser than the one below, 10 equal boxes. Nextgen
-- sinks each interface by compliance, sleeps the lower boxes first (partial sleep) and the top last.
workspace.Gravity = 196.2
PH.part({ Anchored = true, Size = Vector3.new(60, 2, 20), Position = Vector3.new(0, -1, 0) })
for s, stack in { { 5, 1 }, { 5, 10 }, { 10, 1 } } do
	local density = 1
	for i = 1, stack[1] do
		local box = PH.part({ Size = Vector3.new(2, 2, 2), Position = Vector3.new((s - 2) * 15, 2 * i - 1, 0), CustomPhysicalProperties = PhysicalProperties.new(density, 0.5, 0, 1, 1) })
		PH.trace(box, "s" .. s .. "-" .. i)
		density *= stack[2]
	end
end
for f = 1, 120 do
	PH.at(f, function() PH.note("awake", workspace:GetNumAwakeParts()) end)
end
PH.run(120)
