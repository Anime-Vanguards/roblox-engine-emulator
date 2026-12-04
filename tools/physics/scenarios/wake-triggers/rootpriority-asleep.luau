-- physics: frames=120 context=server tags=sleep,wake,root-priority,assemblies,awake-count
-- A sleeping welded pair changes its root at PH75 when the smaller part's RootPriority rises; the awake count and both poses are read.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(30, 2, 20), Position = V(0, -1, 0), Anchored = true })
local base = PH.part({ Name = "Base", Size = V(4, 1, 2), Position = V(0, 0.5, 0) })
local top = PH.part({ Name = "Top", Size = V(1, 1, 1), Position = V(1, 1.5, 0) })
local weld = Instance.new("WeldConstraint")
weld.Part0, weld.Part1 = base, top
weld.Parent = base
PH.trace(base)
PH.trace(top)

for _, f in { 74, 76, 80 } do
	PH.at(f, function()
		PH.note("awake", workspace:GetNumAwakeParts())
		PH.note("root", base.AssemblyRootPart.Name)
	end)
end
PH.at(75, function() top.RootPriority = 5 end)

PH.run()
