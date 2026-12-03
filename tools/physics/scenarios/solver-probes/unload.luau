-- physics: frames=60 context=server tags=contact,stacking,warm-start,solver-probe studio-version=0.747
-- A light box under a box 100 times denser; the heavy box is removed at frame 40 and the light box's response to
-- the lost load shows how the contact's warm-started force carries over.
workspace.Gravity = 196.2
PH.part({ Anchored = true, Size = Vector3.new(20, 2, 20), Position = Vector3.new(0, -1, 0) })
local light = PH.part({ Size = Vector3.new(2, 2, 2), Position = Vector3.new(0, 1, 0), CustomPhysicalProperties = PhysicalProperties.new(1, 0.5, 0, 1, 1) })
local heavy = PH.part({ Size = Vector3.new(2, 2, 2), Position = Vector3.new(0, 3, 0), CustomPhysicalProperties = PhysicalProperties.new(100, 0.5, 0, 1, 1) })
PH.trace(light, "light")
PH.trace(heavy, "heavy")
PH.at(40, function() heavy.Parent = nil end)
PH.run(60)
