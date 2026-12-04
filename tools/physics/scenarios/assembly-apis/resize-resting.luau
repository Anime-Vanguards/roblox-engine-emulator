-- physics: frames=90 context=server tags=resize,size,edit,rest
-- A resting box grows 2 studs upward with BasePart:Resize(Top, 2) at PH30, then shrinks 1 stud on its right face at PH60.
local V = Vector3.new
PH.part({ Name = "Floor", Size = V(30, 2, 20), Position = V(0, -1, 0), Anchored = true })
local box = PH.part({ Name = "Box", Size = V(2, 2, 2), Position = V(0, 1, 0) })
PH.trace(box)
PH.at(30, function() PH.note("grew", tostring(box:Resize(Enum.NormalId.Top, 2))) end)
PH.at(60, function() PH.note("shrank", tostring(box:Resize(Enum.NormalId.Right, -1))) end)

PH.run()
