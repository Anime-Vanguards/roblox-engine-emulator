-- physics: frames=150 context=server tags=quasi-game,conveyor,friction,belt-velocity,obby
-- Split of conveyor-lift-obby: a Wood crate rests on an anchored Fabric conveyor (AssemblyLinearVelocity 10 studs/s) from frame 0, and a second crate drops onto the belt at PH20; both ride to the end and fall off.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(120, 2, 60), Position = V(0, -1, 0), Anchored = true })
local belt = PH.part({ Name = "Belt", Size = V(24, 1, 6), Position = V(-6, 1.5, 0), Anchored = true, Material = Enum.Material.Fabric })
belt.AssemblyLinearVelocity = V(10, 0, 0)
local resting = PH.part({ Name = "Resting", Size = V(1.6, 1.6, 1.6), Position = V(-15, 2.8, -1.5), Material = Enum.Material.Wood })
PH.trace(resting)
PH.at(20, function()
	local dropped = PH.part({ Name = "Dropped", Size = V(1.6, 1.6, 1.6), Position = V(-15, 4.5, 1.5), Material = Enum.Material.Wood })
	PH.trace(dropped)
end)

PH.run()
