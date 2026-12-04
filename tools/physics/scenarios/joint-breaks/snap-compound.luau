-- physics: frames=90 context=server tags=snap,joints,assemblies,impact
-- A two-part compound held by a Snap joint drops onto a plate, then the Snap is disabled and the parts settle separately.
local V = Vector3.new

PH.part({ Name = "Plate", Size = V(30, 2, 30), Position = V(0, -1, 0), Anchored = true })
local base = PH.part({ Name = "Base", Size = V(4, 1, 2), Position = V(0, 4, 0) })
local top = PH.part({ Name = "Top", Size = V(1, 2, 1), Position = V(1.5, 5.5, 0) })
local snap = Instance.new("Snap")
snap.Part0, snap.Part1 = base, top
snap.C0 = CFrame.new(1.5, 1.5, 0)
snap.Parent = base
PH.trace(base)
PH.trace(top)

PH.at(50, function() snap.Enabled = false end)

PH.run()
