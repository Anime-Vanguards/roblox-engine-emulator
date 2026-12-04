-- physics: frames=120 context=server tags=terrain,drop,contact
-- A box and a ball drop onto a Grass terrain slab filled with FillBlock and settle.
local V = Vector3.new
workspace.Terrain:FillBlock(CFrame.new(0, -4, 0), V(40, 8, 40), Enum.Material.Grass)
local box = PH.part({ Name = "Box", Size = V(2, 2, 2), CFrame = CFrame.new(-4, 6, 0) * CFrame.Angles(0.3, 0, 0.2) })
local ball = PH.part({ Name = "Ball", Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Position = V(4, 6, 0) })
PH.trace(box)
PH.trace(ball)

PH.run()
workspace.Terrain:FillBlock(CFrame.new(0, -4, 0), V(48, 16, 48), Enum.Material.Air)
