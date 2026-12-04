-- physics: frames=130 context=server tags=sleep,wake,align-position,movers
-- A sleeping box held by a OneAttachment AlignPosition at its own position gets a target 4 studs away at PH75.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(60, 2, 20), Position = V(0, -1, 0), Anchored = true })
local box = PH.part({ Name = "Box", Size = V(2, 2, 2), Position = V(0, 1, 0) })
local attachment = Instance.new("Attachment", box)
local align = Instance.new("AlignPosition")
align.Mode = Enum.PositionAlignmentMode.OneAttachment
align.Attachment0 = attachment
align.Position = box.Position
align.MaxForce = 3000
align.Responsiveness = 20
align.Parent = box
PH.trace(box)

PH.at(74, function() PH.note("awake-before", workspace:GetNumAwakeParts()) end)
PH.at(75, function() align.Position = box.Position + V(4, 0, 0) end)
PH.at(77, function() PH.note("awake-after", workspace:GetNumAwakeParts()) end)

PH.run()
