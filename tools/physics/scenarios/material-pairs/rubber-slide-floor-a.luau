-- physics: frames=120 context=server tags=friction,material,pairs,slide,rubber
-- Rubber row and column of the material-pair table, slides: the first 12 other materials on Rubber. 2-stud boxes slide at 15 studs/s from PH10 across 80-stud floors: Plastic on Rubber, SmoothPlastic on Rubber, Neon on Rubber, Wood on Rubber, WoodPlanks on Rubber, Marble on Rubber, Slate on Rubber, Concrete on Rubber, Granite on Rubber, Brick on Rubber, Pebble on Rubber, Cobblestone on Rubber.
local V = Vector3.new

for i, pair in { { Enum.Material.Plastic, Enum.Material.Rubber }, { Enum.Material.SmoothPlastic, Enum.Material.Rubber }, { Enum.Material.Neon, Enum.Material.Rubber }, { Enum.Material.Wood, Enum.Material.Rubber }, { Enum.Material.WoodPlanks, Enum.Material.Rubber }, { Enum.Material.Marble, Enum.Material.Rubber }, { Enum.Material.Slate, Enum.Material.Rubber }, { Enum.Material.Concrete, Enum.Material.Rubber }, { Enum.Material.Granite, Enum.Material.Rubber }, { Enum.Material.Brick, Enum.Material.Rubber }, { Enum.Material.Pebble, Enum.Material.Rubber }, { Enum.Material.Cobblestone, Enum.Material.Rubber } } do
	local z = (i - 1) * 8
	PH.part({ Name = "Floor" .. pair[2].Name .. i, Size = V(80, 2, 6), Position = V(20, -1, z), Anchored = true, Material = pair[2] })
	local box = PH.part({ Name = pair[1].Name .. "On" .. pair[2].Name, Size = V(2, 2, 2), Position = V(0, 1, z), Material = pair[1] })
	PH.trace(box)
	PH.at(10, function() box.AssemblyLinearVelocity = V(15, 0, 0) end)
end

PH.run()
