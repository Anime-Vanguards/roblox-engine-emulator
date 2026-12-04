-- physics: frames=130 context=server tags=sleep,wake,massless,assemblies
-- A sleeping welded pair (a heavy root tip past the edge, balanced by a long base) tips over when the base turns Massless at PH75.
local V = Vector3.new

PH.part({ Name = "Ledge", Size = V(10, 2, 10), Position = V(-5, -1, 0), Anchored = true })
local base = PH.part({ Name = "Base", Size = V(6, 1, 2), Position = V(-2, 0.5, 0), CustomPhysicalProperties = PhysicalProperties.new(4, 0.3, 0.5) })
local tip = PH.part({ Name = "Tip", Size = V(1, 1, 1), Position = V(1.5, 0.5, 0), RootPriority = 10 })
local weld = Instance.new("WeldConstraint")
weld.Part0, weld.Part1 = base, tip
weld.Parent = base
PH.trace(base)
PH.trace(tip)

PH.at(74, function() PH.note("awake-before", workspace:GetNumAwakeParts()) end)
PH.at(75, function() base.Massless = true end)
PH.at(77, function() PH.note("awake-after", workspace:GetNumAwakeParts()) end)

PH.run()
