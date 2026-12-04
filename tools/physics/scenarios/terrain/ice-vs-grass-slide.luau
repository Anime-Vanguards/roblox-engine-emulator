-- physics: frames=120 context=server tags=terrain,friction,slide,material
-- Two boxes are pushed at 15 studs/s, one across an Ice terrain strip and one across a Grass terrain strip.
local V = Vector3.new
workspace.Terrain:FillBlock(CFrame.new(20, -4, -6), V(80, 8, 8), Enum.Material.Ice)
workspace.Terrain:FillBlock(CFrame.new(20, -4, 6), V(80, 8, 8), Enum.Material.Grass)
local iceBox = PH.part({ Name = "OnIce", Size = V(2, 2, 2), Position = V(0, 1, -6) })
local grassBox = PH.part({ Name = "OnGrass", Size = V(2, 2, 2), Position = V(0, 1, 6) })
PH.trace(iceBox)
PH.trace(grassBox)
PH.at(20, function()
	iceBox.AssemblyLinearVelocity = V(15, 0, 0)
	grassBox.AssemblyLinearVelocity = V(15, 0, 0)
end)

PH.run()
workspace.Terrain:FillBlock(CFrame.new(20, -4, 0), V(96, 16, 32), Enum.Material.Air)
