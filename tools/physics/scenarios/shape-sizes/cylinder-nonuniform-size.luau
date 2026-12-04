-- physics: frames=150 context=server tags=cylinder,size,shapes,rolling
-- Cylinders with unequal Y and Z sizes (4 x 2 x 6 and 4 x 6 x 2) drop onto a 10-degree incline beside a 4 x 4 x 4 cylinder and roll.
local V = Vector3.new
local slope = CFrame.Angles(math.rad(-10), 0, 0)
PH.part({ Name = "Incline", Size = V(60, 2, 80), CFrame = slope * CFrame.new(0, -1, 0), Anchored = true })
for i, size in { V(4, 2, 6), V(4, 6, 2), V(4, 4, 4) } do
	local cylinder = PH.part({ Name = "Cylinder" .. i, Shape = Enum.PartType.Cylinder, Size = size, CFrame = slope * CFrame.new(-12 + 12 * (i - 1), 5, -20) })
	PH.trace(cylinder)
end

PH.run()
