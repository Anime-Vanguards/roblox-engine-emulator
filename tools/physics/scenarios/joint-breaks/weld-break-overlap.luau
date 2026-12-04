-- physics: frames=90 context=server tags=weld,joints,break,depenetration
-- Two collidable boxes welded half inside each other rest on a plate; destroying the weld leaves them overlapping and the solver pushes them apart.
local V = Vector3.new

PH.part({ Name = "Plate", Size = V(30, 2, 30), Position = V(0, -1, 0), Anchored = true })
local left = PH.part({ Name = "Left", Size = V(2, 2, 2), Position = V(-0.5, 1, 0) })
local right = PH.part({ Name = "Right", Size = V(2, 2, 2), Position = V(0.5, 1, 0) })
local weld = Instance.new("WeldConstraint")
weld.Part0, weld.Part1 = left, right
weld.Parent = left
PH.trace(left)
PH.trace(right)

PH.at(30, function() weld:Destroy() end)

PH.run()
