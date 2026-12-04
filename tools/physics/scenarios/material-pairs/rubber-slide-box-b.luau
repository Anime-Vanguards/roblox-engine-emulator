-- physics: frames=120 context=server tags=friction,material,pairs,slide,rubber
-- Rubber row and column of the material-pair table, slides: Rubber on the last 12 materials (Rubber on Rubber included). 2-stud boxes slide at 15 studs/s from PH10 across 80-stud floors: Rubber on CorrodedMetal, Rubber on DiamondPlate, Rubber on Foil, Rubber on Metal, Rubber on Grass, Rubber on Sand, Rubber on Fabric, Rubber on Ice, Rubber on Glacier, Rubber on Snow, Rubber on Glass, Rubber on Rubber.
local V = Vector3.new

for i, pair in { { Enum.Material.Rubber, Enum.Material.CorrodedMetal }, { Enum.Material.Rubber, Enum.Material.DiamondPlate }, { Enum.Material.Rubber, Enum.Material.Foil }, { Enum.Material.Rubber, Enum.Material.Metal }, { Enum.Material.Rubber, Enum.Material.Grass }, { Enum.Material.Rubber, Enum.Material.Sand }, { Enum.Material.Rubber, Enum.Material.Fabric }, { Enum.Material.Rubber, Enum.Material.Ice }, { Enum.Material.Rubber, Enum.Material.Glacier }, { Enum.Material.Rubber, Enum.Material.Snow }, { Enum.Material.Rubber, Enum.Material.Glass }, { Enum.Material.Rubber, Enum.Material.Rubber } } do
	local z = (i - 1) * 8
	PH.part({ Name = "Floor" .. pair[2].Name .. i, Size = V(80, 2, 6), Position = V(20, -1, z), Anchored = true, Material = pair[2] })
	local box = PH.part({ Name = pair[1].Name .. "On" .. pair[2].Name, Size = V(2, 2, 2), Position = V(0, 1, z), Material = pair[1] })
	PH.trace(box)
	PH.at(10, function() box.AssemblyLinearVelocity = V(15, 0, 0) end)
end

PH.run()
