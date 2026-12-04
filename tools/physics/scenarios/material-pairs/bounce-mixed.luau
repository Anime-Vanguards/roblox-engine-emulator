-- physics: frames=120 context=server tags=bounce,restitution,material,pairs
-- Balls drop 10 studs onto floors of a different material: Rubber on Ice, Ice on Rubber, Plastic on Rubber, Rubber on Plastic, Glass on Wood, Wood on Glass.
local V = Vector3.new

for i, pair in { { Enum.Material.Rubber, Enum.Material.Ice }, { Enum.Material.Ice, Enum.Material.Rubber }, { Enum.Material.Plastic, Enum.Material.Rubber }, { Enum.Material.Rubber, Enum.Material.Plastic }, { Enum.Material.Glass, Enum.Material.Wood }, { Enum.Material.Wood, Enum.Material.Glass } } do
	local x = (i - 1) * 8
	PH.part({ Name = "Floor" .. i, Size = V(6, 2, 6), Position = V(x, -1, 0), Anchored = true, Material = pair[2] })
	local ball = PH.part({ Name = pair[1].Name .. "On" .. pair[2].Name, Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Position = V(x, 11, 0), Material = pair[1] })
	PH.trace(ball)
end

PH.run()
