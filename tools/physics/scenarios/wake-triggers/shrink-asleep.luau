-- physics: frames=120 context=server tags=sleep,wake,size,edit
-- A sleeping 2-stud box shrinks to 1 stud about its centre at PH75, leaving it half a stud above the floor.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(30, 2, 20), Position = V(0, -1, 0), Anchored = true })
local box = PH.part({ Name = "Box", Size = V(2, 2, 2), Position = V(0, 1, 0) })
PH.trace(box)

PH.at(74, function() PH.note("awake-before", workspace:GetNumAwakeParts()) end)
PH.at(75, function() box.Size = V(1, 1, 1) end)
PH.at(77, function() PH.note("awake-after", workspace:GetNumAwakeParts()) end)

PH.run()
