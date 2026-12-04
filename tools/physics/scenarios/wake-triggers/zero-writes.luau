-- physics: frames=130 context=server tags=sleep,wake,velocity,impulse,awake-count
-- One sleeping box receives a zero AssemblyLinearVelocity write at PH75, a zero AssemblyAngularVelocity write at PH90 and a zero ApplyImpulse at PH105.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(30, 2, 20), Position = V(0, -1, 0), Anchored = true })
local box = PH.part({ Name = "Box", Size = V(2, 2, 2), Position = V(0, 1, 0) })
PH.trace(box)

for _, f in { 74, 76, 89, 91, 104, 106 } do
	PH.at(f, function() PH.note("awake", workspace:GetNumAwakeParts()) end)
end
PH.at(75, function() box.AssemblyLinearVelocity = Vector3.zero end)
PH.at(90, function() box.AssemblyAngularVelocity = Vector3.zero end)
PH.at(105, function() box:ApplyImpulse(Vector3.zero) end)

PH.run()
