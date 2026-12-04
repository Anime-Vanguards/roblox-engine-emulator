-- physics: frames=120 context=server tags=custom-properties,material,friction,slide
-- A Plastic box carrying PhysicalProperties.new(Enum.Material.Ice) slides beside a box whose Material is Ice.
local V = Vector3.new

PH.part({ Name = "Track", Size = V(80, 2, 20), Position = V(20, -1, 0), Anchored = true })
local custom = PH.part({ Name = "IceProperties", Size = V(2, 2, 2), Position = V(0, 1, -4), CustomPhysicalProperties = PhysicalProperties.new(Enum.Material.Ice) })
local ice = PH.part({ Name = "IceMaterial", Size = V(2, 2, 2), Position = V(0, 1, 4), Material = Enum.Material.Ice })
PH.trace(custom)
PH.trace(ice)
PH.at(10, function()
	custom.AssemblyLinearVelocity = V(15, 0, 0)
	ice.AssemblyLinearVelocity = V(15, 0, 0)
	PH.note("custom-mass", custom.AssemblyMass)
	PH.note("ice-mass", ice.AssemblyMass)
end)

PH.run()
