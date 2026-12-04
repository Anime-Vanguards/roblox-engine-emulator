-- physics: frames=180 context=server tags=terrain,water,buoyancy
-- A light box (density 0.3) and a heavy box (density 3) are dropped into a terrain water pool; one floats, one sinks.
local V = Vector3.new
workspace.Terrain:FillBlock(CFrame.new(0, -10, 0), V(40, 4, 40), Enum.Material.Rock)
workspace.Terrain:FillBlock(CFrame.new(0, -4, 0), V(40, 8, 40), Enum.Material.Water)
local light = PH.part({ Name = "Light", Size = V(2, 2, 2), Position = V(-4, 4, 0), CustomPhysicalProperties = PhysicalProperties.new(0.3, 0.3, 0.5) })
local heavy = PH.part({ Name = "Heavy", Size = V(2, 2, 2), Position = V(4, 4, 0), CustomPhysicalProperties = PhysicalProperties.new(3, 0.3, 0.5) })
PH.trace(light)
PH.trace(heavy)

PH.run()
workspace.Terrain:FillBlock(CFrame.new(0, -6, 0), V(48, 20, 48), Enum.Material.Air)
