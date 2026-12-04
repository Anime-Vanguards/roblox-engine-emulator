-- physics: frames=150 context=server tags=spring,limits,constraint-props
-- A weight hangs from a soft spring with LimitsEnabled (MinLength 2, MaxLength 5); dropped from the hook, it is caught by the length stop.
local V = Vector3.new

local hook = PH.part({ Name = "Hook", Size = V(1, 1, 1), Position = V(0, 20, 0), Anchored = true, CanCollide = false })
local weight = PH.part({ Name = "Weight", Size = V(2, 2, 2), Position = V(0, 17, 0), CanCollide = false })
local a0 = Instance.new("Attachment", hook)
local a1 = Instance.new("Attachment", weight)
a1.Position = V(0, 1, 0)
local spring = Instance.new("SpringConstraint")
spring.Attachment0, spring.Attachment1 = a0, a1
spring.FreeLength = 2
spring.Stiffness = 20
spring.Damping = 0.5
spring.LimitsEnabled = true
spring.MinLength = 2
spring.MaxLength = 5
spring.Parent = hook
PH.trace(weight)
PH.at(149, function() PH.note("length", spring.CurrentLength) end)

PH.run()
