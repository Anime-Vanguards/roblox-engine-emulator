-- physics: frames=150 context=server tags=block,thin,stack,shapes
-- Five 0.1-stud plates drop one above another onto a floor and settle into a stack.
local V = Vector3.new
PH.part({ Name = "Floor", Size = V(30, 2, 30), Position = V(0, -1, 0), Anchored = true })
for i = 1, 5 do
	local plate = PH.part({ Name = "Plate" .. i, Size = V(4, 0.1, 4), CFrame = CFrame.new(0.1 * i, 0.5 + 0.6 * i, 0) * CFrame.Angles(0, 0.2 * i, 0) })
	PH.trace(plate)
end

PH.run()
