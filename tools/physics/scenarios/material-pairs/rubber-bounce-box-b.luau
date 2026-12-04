-- physics: frames=120 context=server tags=elasticity,material,pairs,bounce,rubber
-- Rubber row and column of the material-pair table, bounces: Rubber on the last 12 materials (Rubber on Rubber included). 2-stud balls dropped from 8 studs: Rubber on CorrodedMetal, Rubber on DiamondPlate, Rubber on Foil, Rubber on Metal, Rubber on Grass, Rubber on Sand, Rubber on Fabric, Rubber on Ice, Rubber on Glacier, Rubber on Snow, Rubber on Glass, Rubber on Rubber.
local V = Vector3.new

for i, pair in { { Enum.Material.Rubber, Enum.Material.CorrodedMetal }, { Enum.Material.Rubber, Enum.Material.DiamondPlate }, { Enum.Material.Rubber, Enum.Material.Foil }, { Enum.Material.Rubber, Enum.Material.Metal }, { Enum.Material.Rubber, Enum.Material.Grass }, { Enum.Material.Rubber, Enum.Material.Sand }, { Enum.Material.Rubber, Enum.Material.Fabric }, { Enum.Material.Rubber, Enum.Material.Ice }, { Enum.Material.Rubber, Enum.Material.Glacier }, { Enum.Material.Rubber, Enum.Material.Snow }, { Enum.Material.Rubber, Enum.Material.Glass }, { Enum.Material.Rubber, Enum.Material.Rubber } } do
	local x = (i - 1) * 8
	PH.part({ Name = "Floor" .. pair[2].Name .. i, Size = V(6, 2, 6), Position = V(x, -1, 0), Anchored = true, Material = pair[2] })
	local ball = PH.part({ Name = pair[1].Name .. "On" .. pair[2].Name, Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Position = V(x, 9, 0), Material = pair[1] })
	PH.trace(ball)
end

PH.run()
