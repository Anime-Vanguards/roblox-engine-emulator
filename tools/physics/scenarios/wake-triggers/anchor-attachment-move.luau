-- physics: frames=150 context=server tags=sleep,wake,rope,attachments
-- A bob hangs at rest on a taut rope; at PH75 the anchor-side Attachment moves 2 studs sideways and the bob swings if woken.
local V = Vector3.new

local anchor = PH.part({ Name = "Anchor", Size = V(6, 1, 1), Position = V(0, 30, 0), Anchored = true, CanCollide = false })
local bob = PH.part({ Name = "Bob", Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Position = V(0, 24, 0), CanCollide = false })
local a0 = Instance.new("Attachment", anchor)
local a1 = Instance.new("Attachment", bob)
local rope = Instance.new("RopeConstraint")
rope.Attachment0, rope.Attachment1 = a0, a1
rope.Length = 6
rope.Parent = anchor
PH.trace(bob)

PH.at(74, function() PH.note("awake-before", workspace:GetNumAwakeParts()) end)
PH.at(75, function() a0.Position = V(2, 0, 0) end)
PH.at(77, function() PH.note("awake-after", workspace:GetNumAwakeParts()) end)

PH.run()
