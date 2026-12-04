-- physics: frames=120 context=server tags=elasticity,material,pairs,bounce,sample
-- Material-pair restitution sample: 2-stud balls dropped from 8 studs onto floors of another material: Plastic on Marble, Wood on Foil, Slate on Rubber, Brick on Granite, CorrodedMetal on Sand, Metal on Neon, Fabric on Cobblestone, Snow on Glacier.
local V = Vector3.new

for i, pair in { { Enum.Material.Plastic, Enum.Material.Marble }, { Enum.Material.Wood, Enum.Material.Foil }, { Enum.Material.Slate, Enum.Material.Rubber }, { Enum.Material.Brick, Enum.Material.Granite }, { Enum.Material.CorrodedMetal, Enum.Material.Sand }, { Enum.Material.Metal, Enum.Material.Neon }, { Enum.Material.Fabric, Enum.Material.Cobblestone }, { Enum.Material.Snow, Enum.Material.Glacier } } do
	local x = (i - 1) * 8
	PH.part({ Name = "Floor" .. pair[2].Name .. i, Size = V(6, 2, 6), Position = V(x, -1, 0), Anchored = true, Material = pair[2] })
	local ball = PH.part({ Name = pair[1].Name .. "On" .. pair[2].Name, Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Position = V(x, 9, 0), Material = pair[1] })
	PH.trace(ball)
end

PH.run()
