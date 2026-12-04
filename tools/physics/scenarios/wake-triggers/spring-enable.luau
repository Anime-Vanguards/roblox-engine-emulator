-- physics: frames=130 context=server tags=sleep,wake,spring,constraint
-- A sleeping box is tied to an anchored hook above by a disabled stretched spring; enabling it at PH75 lifts the box.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(30, 2, 20), Position = V(0, -1, 0), Anchored = true })
local hook = PH.part({ Name = "Hook", Size = V(1, 1, 1), Position = V(0, 12, 0), Anchored = true, CanCollide = false })
local box = PH.part({ Name = "Box", Size = V(2, 2, 2), Position = V(0, 1, 0) })
local a0 = Instance.new("Attachment", hook)
local a1 = Instance.new("Attachment", box)
a1.Position = V(0, 1, 0)
local spring = Instance.new("SpringConstraint")
spring.Attachment0, spring.Attachment1 = a0, a1
spring.FreeLength = 4
spring.Stiffness = 100
spring.Damping = 5
spring.Enabled = false
spring.Parent = hook
PH.trace(box)

PH.at(74, function() PH.note("awake-before", workspace:GetNumAwakeParts()) end)
PH.at(75, function() spring.Enabled = true end)
PH.at(77, function() PH.note("awake-after", workspace:GetNumAwakeParts()) end)

PH.run()
