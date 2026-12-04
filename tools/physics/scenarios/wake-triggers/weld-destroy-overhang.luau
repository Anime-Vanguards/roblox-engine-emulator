-- physics: frames=130 context=server tags=sleep,wake,weld,break
-- A sleeping box carries a welded tip hanging past the floor's edge; destroying the weld at PH75 drops the tip and leaves the box.
local V = Vector3.new

PH.part({ Name = "Ledge", Size = V(10, 2, 10), Position = V(-5, -1, 0), Anchored = true })
local box = PH.part({ Name = "Box", Size = V(3, 2, 2), Position = V(-1.5, 1, 0) })
local tip = PH.part({ Name = "Tip", Size = V(1, 1, 1), Position = V(0.5, 1, 0) })
local weld = Instance.new("WeldConstraint")
weld.Part0, weld.Part1 = box, tip
weld.Parent = box
PH.trace(box)
PH.trace(tip)

PH.at(74, function() PH.note("awake-before", workspace:GetNumAwakeParts()) end)
PH.at(75, function() weld:Destroy() end)
PH.at(77, function() PH.note("awake-after", workspace:GetNumAwakeParts()) end)

PH.run()
