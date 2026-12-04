-- physics: frames=90 context=server tags=rope,joints,break,release
-- A taut rope pendulum is switched off (Enabled = false) at the bottom of its swing and the bob flies off tangentially.
local V = Vector3.new

local anchor = PH.part({ Name = "Anchor", Size = V(1, 1, 1), Position = V(0, 30, 0), Anchored = true, CanCollide = false })
local bob = PH.part({ Name = "Bob", Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Position = V(8, 30, 0), CanCollide = false })
local a0 = Instance.new("Attachment", anchor)
local a1 = Instance.new("Attachment", bob)
local rope = Instance.new("RopeConstraint")
rope.Attachment0, rope.Attachment1 = a0, a1
rope.Length = 8
rope.Parent = anchor
PH.trace(bob)

PH.at(30, function() rope.Enabled = false end)

PH.run()
