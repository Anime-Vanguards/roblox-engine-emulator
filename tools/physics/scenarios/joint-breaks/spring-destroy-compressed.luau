-- physics: frames=90 context=server tags=spring,joints,break,release
-- A block pressed onto a stiff spring settles, then the spring is destroyed and the block drops to the floor.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(20, 2, 20), Position = V(0, -1, 0), Anchored = true })
local base = PH.part({ Name = "Base", Size = V(4, 1, 4), Position = V(0, 0.5, 0), Anchored = true })
local block = PH.part({ Name = "Block", Size = V(2, 2, 2), Position = V(0, 5, 0) })
local a0 = Instance.new("Attachment", base)
a0.Position = V(0, 0.5, 0)
local a1 = Instance.new("Attachment", block)
a1.Position = V(0, -1, 0)
local spring = Instance.new("SpringConstraint")
spring.Attachment0, spring.Attachment1 = a0, a1
spring.FreeLength = 4
spring.Stiffness = 200
spring.Damping = 10
spring.Parent = base
PH.trace(block)

PH.at(50, function() spring:Destroy() end)

PH.run()
