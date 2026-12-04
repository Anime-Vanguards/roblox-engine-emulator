-- physics: frames=120 context=server tags=friction,material,pairs,slide,sample
-- Material-pair sample b of 4 (24 pairs spread over the table, each material once as the box): boxes slide at 15 studs/s from PH10 across floors of another material: Slate on DiamondPlate, Concrete on Fabric, Granite on Rubber, Brick on WoodPlanks, Pebble on Brick, Cobblestone on Foil.
local V = Vector3.new

for i, pair in { { Enum.Material.Slate, Enum.Material.DiamondPlate }, { Enum.Material.Concrete, Enum.Material.Fabric }, { Enum.Material.Granite, Enum.Material.Rubber }, { Enum.Material.Brick, Enum.Material.WoodPlanks }, { Enum.Material.Pebble, Enum.Material.Brick }, { Enum.Material.Cobblestone, Enum.Material.Foil } } do
	local z = (i - 1) * 8
	PH.part({ Name = "Floor" .. pair[2].Name .. i, Size = V(80, 2, 6), Position = V(20, -1, z), Anchored = true, Material = pair[2] })
	local box = PH.part({ Name = pair[1].Name .. "On" .. pair[2].Name, Size = V(2, 2, 2), Position = V(0, 1, z), Material = pair[1] })
	PH.trace(box)
	PH.at(10, function() box.AssemblyLinearVelocity = V(15, 0, 0) end)
end

PH.run()
