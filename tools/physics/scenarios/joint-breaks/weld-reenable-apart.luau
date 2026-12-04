-- physics: frames=90 context=server tags=weld,joints,edit,assemblies
-- A Weld is disabled, the two parts drift apart, and re-enabling it pulls them back to the weld's C0/C1 offset as one assembly.
local V = Vector3.new

workspace.Gravity = 0
local body = PH.part({ Name = "Body", Size = V(2, 2, 2), Position = V(0, 40, 0), CanCollide = false })
local tip = PH.part({ Name = "Tip", Size = V(1, 1, 1), Position = V(2, 40, 0), CanCollide = false })
local weld = Instance.new("Weld")
weld.Part0, weld.Part1 = body, tip
weld.C0 = CFrame.new(2, 0, 0)
weld.Parent = body
PH.trace(body)
PH.trace(tip)

PH.at(10, function() weld.Enabled = false end)
PH.at(12, function() tip.AssemblyLinearVelocity = V(0, 3, 0) end)
PH.at(40, function() weld.Enabled = true end)

PH.run()
