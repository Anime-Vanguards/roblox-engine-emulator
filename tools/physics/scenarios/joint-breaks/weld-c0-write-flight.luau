-- physics: frames=150 context=server tags=weld,motor6d,joints,c0,mutation,load
-- Joint frames rewritten under motion: a spinning Weld pair in flight has C0 moved at PH20 and C1 turned at PH40, and a Motor6D-held arm on a resting body has its C0 swung at PH60 while it carries a block.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(80, 2, 40), Position = V(0, -1, 0), Anchored = true })

local core = PH.part({ Name = "Core", Size = V(2, 1, 1), Position = V(-10, 20, 0) })
local tip = PH.part({ Name = "Tip", Size = V(1, 1, 1), Position = V(-8.5, 20, 0), CustomPhysicalProperties = PhysicalProperties.new(4, 0.3, 0.5) })
local weld = Instance.new("Weld")
weld.Part0, weld.Part1 = core, tip
weld.C0 = CFrame.new(1.5, 0, 0)
weld.Parent = core
PH.trace(core)
PH.trace(tip)
PH.at(2, function() core.AssemblyAngularVelocity = V(0, 1, 3) end)
PH.at(20, function() weld.C0 = CFrame.new(0, 1.5, 0) end)
PH.at(40, function() weld.C1 = CFrame.Angles(0, math.rad(45), 0) end)

local body = PH.part({ Name = "Body", Size = V(4, 2, 2), Position = V(10, 1, 0) })
local arm = PH.part({ Name = "Arm", Size = V(4, 0.5, 1), Position = V(14, 1.75, 0) })
local motor = Instance.new("Motor6D")
motor.Part0, motor.Part1 = body, arm
motor.C0 = CFrame.new(2, 0.75, 0)
motor.C1 = CFrame.new(-2, 0, 0)
motor.Parent = body
local block = PH.part({ Name = "Block", Size = V(1, 1, 1), Position = V(15, 2.5, 0) })
PH.trace(body)
PH.trace(block)
PH.at(60, function() motor.C0 = CFrame.new(2, 0.75, 0) * CFrame.Angles(0, 0, math.rad(40)) end)

PH.run()
