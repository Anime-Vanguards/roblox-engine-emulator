-- physics: frames=90 context=server tags=hinge,joints,edit,attachments
-- A swinging hinge pendulum's arm-side Attachment moves to a second free part at mid-swing; the hinge then drives the new part.
local V = Vector3.new

local pivot = PH.part({ Name = "Pivot", Size = V(1, 1, 1), Position = V(0, 30, 0), Anchored = true, CanCollide = false })
local arm = PH.part({ Name = "Arm", Size = V(6, 1, 1), Position = V(3.5, 30, 0), CanCollide = false })
local spare = PH.part({ Name = "Spare", Size = V(2, 2, 2), Position = V(0, 24, 0), CanCollide = false })
local a0 = Instance.new("Attachment")
a0.CFrame = CFrame.Angles(0, math.pi / 2, 0)
a0.Parent = pivot
local a1 = Instance.new("Attachment")
a1.CFrame = CFrame.new(-3.5, 0, 0) * CFrame.Angles(0, math.pi / 2, 0)
a1.Parent = arm
local hinge = Instance.new("HingeConstraint")
hinge.Attachment0, hinge.Attachment1 = a0, a1
hinge.Parent = pivot
PH.trace(arm)
PH.trace(spare)

PH.at(28, function() a1.Parent = spare end)

PH.run()
