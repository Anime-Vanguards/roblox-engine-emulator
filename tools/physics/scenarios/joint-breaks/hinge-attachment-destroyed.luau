-- physics: frames=90 context=server tags=hinge,joints,break,attachments
-- A swinging hinge pendulum loses its arm-side Attachment at mid-swing and flies off on its own.
local V = Vector3.new

local pivot = PH.part({ Name = "Pivot", Size = V(1, 1, 1), Position = V(0, 30, 0), Anchored = true, CanCollide = false })
local arm = PH.part({ Name = "Arm", Size = V(6, 1, 1), Position = V(3.5, 30, 0), CanCollide = false })
local a0 = Instance.new("Attachment")
a0.CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(0, math.pi / 2, 0)
a0.Parent = pivot
local a1 = Instance.new("Attachment")
a1.CFrame = CFrame.new(-3.5, 0, 0) * CFrame.Angles(0, math.pi / 2, 0)
a1.Parent = arm
local hinge = Instance.new("HingeConstraint")
hinge.Attachment0, hinge.Attachment1 = a0, a1
hinge.Parent = pivot
PH.trace(arm)

PH.at(28, function() a1:Destroy() end)

PH.run()
