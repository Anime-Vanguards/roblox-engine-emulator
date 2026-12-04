-- physics: frames=120 context=server tags=sleep,wake,cframe,edit
-- Four sleeping boxes are written at PH75: CFrame to its own value, CFrame raised 0.5 stud, Position raised 0.5 stud and PivotTo raised 0.5 stud.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(60, 2, 20), Position = V(0, -1, 0), Anchored = true })
local boxes = {}
for i, name in { "Same", "CFrame", "Position", "Pivot" } do
	local box = PH.part({ Name = name, Size = V(2, 2, 2), Position = V(-15 + 10 * (i - 1), 1, 0) })
	boxes[name] = box
	PH.trace(box)
end

PH.at(75, function()
	boxes.Same.CFrame = boxes.Same.CFrame
	boxes.CFrame.CFrame = boxes.CFrame.CFrame + V(0, 0.5, 0)
	boxes.Position.Position = boxes.Position.Position + V(0, 0.5, 0)
	boxes.Pivot:PivotTo(boxes.Pivot:GetPivot() + V(0, 0.5, 0))
end)

PH.run()
