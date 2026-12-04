-- physics: frames=160 context=server tags=quasi-game,moving-platform,friction,kinematic,obby
-- Split of conveyor-lift-obby without the overlap: a Wood crate rests on an anchored platform that the script moves by CFrame every frame from PH20 (x = 8 sin, quarter period) and holds at x = 8 from PH65; the platform slides out from under the crate, which drops to the floor.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(120, 2, 60), Position = V(0, -1, 0), Anchored = true })
local mover = PH.part({ Name = "Mover", Size = V(6, 1, 6), Position = V(0, 1, 18), Anchored = true })
local rider = PH.part({ Name = "Rider", Size = V(1.6, 1.6, 1.6), Position = V(0, 2.3, 18), Material = Enum.Material.Wood })
PH.trace(rider)
for f = 20, 65 do
	PH.at(f, function() mover.CFrame = CFrame.new(8 * math.sin((f - 20) * math.pi / 90), 1, 18) end)
end

PH.run()
