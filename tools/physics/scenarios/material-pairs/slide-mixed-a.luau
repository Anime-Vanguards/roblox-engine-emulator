-- physics: frames=120 context=server tags=friction,material,pairs,slide
-- Boxes slide at 15 studs/s across floors of a different material: Ice on Rubber, Rubber on Ice, Plastic on Ice, Ice on Plastic, Metal on Wood, Wood on Metal.
local V = Vector3.new

for i, pair in { { Enum.Material.Ice, Enum.Material.Rubber }, { Enum.Material.Rubber, Enum.Material.Ice }, { Enum.Material.Plastic, Enum.Material.Ice }, { Enum.Material.Ice, Enum.Material.Plastic }, { Enum.Material.Metal, Enum.Material.Wood }, { Enum.Material.Wood, Enum.Material.Metal } } do
	local z = (i - 1) * 8
	PH.part({ Name = "Floor" .. pair[2].Name .. i, Size = V(80, 2, 6), Position = V(20, -1, z), Anchored = true, Material = pair[2] })
	local box = PH.part({ Name = pair[1].Name .. "On" .. pair[2].Name, Size = V(2, 2, 2), Position = V(0, 1, z), Material = pair[1] })
	PH.trace(box)
	PH.at(10, function() box.AssemblyLinearVelocity = V(15, 0, 0) end)
end

PH.run()
