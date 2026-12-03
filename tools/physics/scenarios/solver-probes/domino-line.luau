-- physics: frames=120 context=server tags=contact,dominoes,solver-probe studio-version=0.747
-- Ten 0.4 x 4 x 2 dominoes 2.2 studs apart, the first pushed by an impulse at frame 3. Nextgen keeps the standing
-- dominoes in the falling ones' island and switches between the block-diagonal direct solver and SIMD PCR as rows
-- between dominoes come and go.
workspace.Gravity = 196.2
PH.part({ Anchored = true, Size = Vector3.new(60, 2, 10), Position = Vector3.new(10, -1, 0) })
local first
for i = 1, 10 do
	local d = PH.part({ Size = Vector3.new(0.4, 4, 2), Position = Vector3.new(i * 2.2, 2, 0) })
	PH.trace(d, "d" .. i)
	if i == 1 then first = d end
end
PH.at(3, function() first:ApplyImpulse(Vector3.new(first.AssemblyMass * 8, 0, 0), first.Position + Vector3.new(0, 1.5, 0)) end)
PH.run(120)
