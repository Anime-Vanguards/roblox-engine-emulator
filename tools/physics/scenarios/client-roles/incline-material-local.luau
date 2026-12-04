-- physics: frames=130 context=client tags=client,sleep,wake,material,incline
-- A playing client's local Plastic box sleeps on a 10-degree incline and becomes Ice at PH75.
local V = Vector3.new
local slope = CFrame.Angles(0, 0, math.rad(10))
PH.part({ Name = "Incline", Size = V(40, 2, 20), CFrame = slope * CFrame.new(0, -1, 0), Anchored = true })
local box = PH.part({ Name = "Box", Size = V(2, 2, 2), CFrame = slope * CFrame.new(0, 1, 0) })
PH.trace(box)
PH.at(74, function() PH.note("awake-before", workspace:GetNumAwakeParts()) end)
PH.at(75, function() box.Material = Enum.Material.Ice end)
PH.at(77, function() PH.note("awake-after", workspace:GetNumAwakeParts()) end)

PH.run()
