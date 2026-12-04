-- physics: frames=120 context=server tags=shape,edit,rolling,incline
-- A box resting on a 15-degree Plastic incline becomes a ball (Shape = Ball) at PH40 and rolls away.
local V = Vector3.new
local slope = CFrame.Angles(0, 0, math.rad(-15))
PH.part({ Name = "Incline", Size = V(60, 2, 20), CFrame = slope * CFrame.new(0, -1, 0), Anchored = true })
local box = PH.part({ Name = "Shape", Size = V(2, 2, 2), CFrame = slope * CFrame.new(-10, 1, 0) })
PH.trace(box)
PH.at(40, function() box.Shape = Enum.PartType.Ball end)

PH.run()
