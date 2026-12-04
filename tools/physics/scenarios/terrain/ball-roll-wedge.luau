-- physics: frames=180 context=server tags=terrain,rolling,slope
-- A ball rolls down a Rock terrain slope made with FillWedge onto a terrain floor.
local V = Vector3.new
workspace.Terrain:FillBlock(CFrame.new(10, -4, 0), V(60, 8, 20), Enum.Material.Rock)
workspace.Terrain:FillWedge(CFrame.new(-8, 4, 0) * CFrame.Angles(0, math.pi / 2, 0), V(16, 8, 24), Enum.Material.Rock)
local ball = PH.part({ Name = "Ball", Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Position = V(-16, 10, 0) })
PH.trace(ball)

PH.run()
workspace.Terrain:FillBlock(CFrame.new(10, 0, 0), V(80, 24, 32), Enum.Material.Air)
