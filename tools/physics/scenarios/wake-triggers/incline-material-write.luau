-- physics: frames=130 context=server tags=sleep,wake,material,friction,incline
-- Three Plastic boxes fall asleep on a 10-degree incline held by friction; at PH75 one becomes Ice, one gets zero custom friction and one only changes colour.
local V = Vector3.new

local slope = CFrame.Angles(0, 0, math.rad(10))
PH.part({ Name = "Incline", Size = V(40, 2, 30), CFrame = slope * CFrame.new(0, -1, 0), Anchored = true })
local boxes = {}
for i, name in { "Ice", "Frictionless", "Colour" } do
	local box = PH.part({ Name = name, Size = V(2, 2, 2), CFrame = slope * CFrame.new(0, 1, -10 + 10 * (i - 1)), Material = Enum.Material.Plastic })
	boxes[name] = box
	PH.trace(box)
end

PH.at(74, function() PH.note("awake-before", workspace:GetNumAwakeParts()) end)
PH.at(75, function()
	boxes.Ice.Material = Enum.Material.Ice
	boxes.Frictionless.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0, 0.5)
	boxes.Colour.Color = Color3.new(1, 0, 0)
end)
PH.at(77, function() PH.note("awake-after", workspace:GetNumAwakeParts()) end)

PH.run()
