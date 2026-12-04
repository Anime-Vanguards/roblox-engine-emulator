-- physics: frames=150 context=server tags=wedge,cornerwedge,shapes,slide,incline
-- A WedgePart lies on its sloped face on a 30-degree Ice ramp and slides; a CornerWedgePart released beside it tumbles.
local V = Vector3.new
local slope = CFrame.Angles(0, 0, math.rad(-30))
PH.part({ Name = "Ramp", Size = V(60, 2, 30), CFrame = slope * CFrame.new(0, -1, 0), Anchored = true, Material = Enum.Material.Ice })
local wedge = PH.part({ ClassName = "WedgePart", Name = "Wedge", Size = V(2, 2, 2), CFrame = slope * CFrame.new(-10, 1.2, -6) * CFrame.Angles(0, 0, math.rad(45)) })
local corner = PH.part({ ClassName = "CornerWedgePart", Name = "Corner", Size = V(2, 2, 2), CFrame = slope * CFrame.new(-10, 2, 6) })
PH.trace(wedge)
PH.trace(corner)

PH.run()
