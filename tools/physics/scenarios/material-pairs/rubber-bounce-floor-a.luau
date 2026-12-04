-- physics: frames=120 context=server tags=elasticity,material,pairs,bounce,rubber
-- Rubber row and column of the material-pair table, bounces: the first 12 other materials on Rubber. 2-stud balls dropped from 8 studs: Plastic on Rubber, SmoothPlastic on Rubber, Neon on Rubber, Wood on Rubber, WoodPlanks on Rubber, Marble on Rubber, Slate on Rubber, Concrete on Rubber, Granite on Rubber, Brick on Rubber, Pebble on Rubber, Cobblestone on Rubber.
local V = Vector3.new

for i, pair in { { Enum.Material.Plastic, Enum.Material.Rubber }, { Enum.Material.SmoothPlastic, Enum.Material.Rubber }, { Enum.Material.Neon, Enum.Material.Rubber }, { Enum.Material.Wood, Enum.Material.Rubber }, { Enum.Material.WoodPlanks, Enum.Material.Rubber }, { Enum.Material.Marble, Enum.Material.Rubber }, { Enum.Material.Slate, Enum.Material.Rubber }, { Enum.Material.Concrete, Enum.Material.Rubber }, { Enum.Material.Granite, Enum.Material.Rubber }, { Enum.Material.Brick, Enum.Material.Rubber }, { Enum.Material.Pebble, Enum.Material.Rubber }, { Enum.Material.Cobblestone, Enum.Material.Rubber } } do
	local x = (i - 1) * 8
	PH.part({ Name = "Floor" .. pair[2].Name .. i, Size = V(6, 2, 6), Position = V(x, -1, 0), Anchored = true, Material = pair[2] })
	local ball = PH.part({ Name = pair[1].Name .. "On" .. pair[2].Name, Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Position = V(x, 9, 0), Material = pair[1] })
	PH.trace(ball)
end

PH.run()
