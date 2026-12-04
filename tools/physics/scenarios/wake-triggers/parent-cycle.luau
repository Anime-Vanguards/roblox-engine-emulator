-- physics: frames=120 context=server tags=sleep,wake,parenting,awake-count
-- A sleeping box is removed from Workspace at PH75 and returned at PH76; the awake count is read around both writes.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(30, 2, 20), Position = V(0, -1, 0), Anchored = true })
local box = PH.part({ Name = "Box", Size = V(2, 2, 2), Position = V(0, 1, 0) })
PH.trace(box)

for _, f in { 74, 76, 77, 80, 110 } do
	PH.at(f, function() PH.note("awake", workspace:GetNumAwakeParts()) end)
end
PH.at(75, function() box.Parent = nil end)
PH.at(76, function() box.Parent = workspace end)

PH.run()
