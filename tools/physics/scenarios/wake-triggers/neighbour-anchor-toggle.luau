-- physics: frames=130 context=server tags=sleep,wake,anchored,awake-count
-- Two touching boxes sleep side by side; one is anchored at PH75 and unanchored at PH95 while the awake count is read around each write.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(30, 2, 20), Position = V(0, -1, 0), Anchored = true })
local a = PH.part({ Name = "A", Size = V(2, 2, 2), Position = V(-1, 1, 0) })
local b = PH.part({ Name = "B", Size = V(2, 2, 2), Position = V(1, 1, 0) })
PH.trace(a)
PH.trace(b)

for _, f in { 74, 76, 80, 94, 96, 100 } do
	PH.at(f, function() PH.note("awake", workspace:GetNumAwakeParts()) end)
end
PH.at(75, function() b.Anchored = true end)
PH.at(95, function() b.Anchored = false end)

PH.run()
