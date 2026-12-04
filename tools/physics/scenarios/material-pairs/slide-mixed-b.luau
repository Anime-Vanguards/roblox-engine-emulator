-- physics: frames=120 context=server tags=friction,material,pairs,slide
-- Boxes slide at 15 studs/s across floors of a different material: Glass on Sand, Sand on Glass, Concrete on Fabric, Fabric on Concrete, Snow on Brick, Brick on Snow.
local V = Vector3.new

for i, pair in { { Enum.Material.Glass, Enum.Material.Sand }, { Enum.Material.Sand, Enum.Material.Glass }, { Enum.Material.Concrete, Enum.Material.Fabric }, { Enum.Material.Fabric, Enum.Material.Concrete }, { Enum.Material.Snow, Enum.Material.Brick }, { Enum.Material.Brick, Enum.Material.Snow } } do
	local z = (i - 1) * 8
	PH.part({ Name = "Floor" .. pair[2].Name .. i, Size = V(80, 2, 6), Position = V(20, -1, z), Anchored = true, Material = pair[2] })
	local box = PH.part({ Name = pair[1].Name .. "On" .. pair[2].Name, Size = V(2, 2, 2), Position = V(0, 1, z), Material = pair[1] })
	PH.trace(box)
	PH.at(10, function() box.AssemblyLinearVelocity = V(15, 0, 0) end)
end

PH.run()
