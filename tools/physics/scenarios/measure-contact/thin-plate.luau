-- physics: frames=60 context=server tags=contact,thin-part,free-fall
-- Blocks thinner than 0.05 collide 0.05 thick (CONTACT-O, from the zz-probe thin-plate probes). Per plate thickness:
-- 1-stud cubes fall from rest onto anchored 3x3 plates from 25 heights 0.025 apart, so the last free 60 Hz step
-- before landing ends at every depth from 0 to one step inside the plate's top; one cube is placed on a plate, one
-- 0.02 above one, and a 2x2 sheet of that thickness is placed on a thick floor.
local V = Vector3.new
workspace.Gravity = 196.2
PH.part({ Name = "Floor", Anchored = true, Size = V(6, 1, 16), Position = V(124, -0.5, 8) })
for row, t in { 0.001, 0.01, 0.05 } do
	local z = row * 4
	for k = 0, 24 do
		PH.part({ Name = "P" .. row .. "_" .. k, Anchored = true, Size = V(3, t, 3), Position = V(k * 4, 0, z) })
		PH.trace(PH.part({ Name = "Drop" .. row .. "_" .. k, Size = V(1, 1, 1), Position = V(k * 4, t / 2 + 3.9 + k * 0.025, z) }))
	end
	PH.part({ Name = "Q" .. row, Anchored = true, Size = V(3, t, 3), Position = V(104, 0, z) })
	PH.trace(PH.part({ Name = "On" .. row, Size = V(1, 1, 1), Position = V(104, t / 2 + 0.5, z) }))
	PH.part({ Name = "R" .. row, Anchored = true, Size = V(3, t, 3), Position = V(112, 0, z) })
	PH.trace(PH.part({ Name = "Above" .. row, Size = V(1, 1, 1), Position = V(112, t / 2 + 0.52, z) }))
	PH.trace(PH.part({ Name = "Sheet" .. row, Size = V(2, t, 2), Position = V(124, t / 2, z) }))
end
PH.run(60)
