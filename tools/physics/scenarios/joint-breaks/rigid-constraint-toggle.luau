-- physics: frames=90 context=server tags=rigid-constraint,joints,edit,assemblies
-- A RigidConstraint joins two parts through offset attachments during a spinning flight; it is disabled, then re-enabled after the parts drift.
local V = Vector3.new

workspace.Gravity = 0
local body = PH.part({ Name = "Body", Size = V(2, 2, 2), Position = V(0, 40, 0), CanCollide = false })
local tip = PH.part({ Name = "Tip", Size = V(1, 1, 2), Position = V(0, 40, 2.5), CanCollide = false })
local a0 = Instance.new("Attachment")
a0.CFrame = CFrame.new(0, 0, 1) * CFrame.Angles(0, 0.3, 0)
a0.Parent = body
local a1 = Instance.new("Attachment")
a1.CFrame = CFrame.new(0, 0, -1.5) * CFrame.Angles(0, 0.3, 0)
a1.Parent = tip
local rigid = Instance.new("RigidConstraint")
rigid.Attachment0, rigid.Attachment1 = a0, a1
rigid.Parent = body
PH.trace(body)
PH.trace(tip)

PH.at(2, function() body.AssemblyAngularVelocity = V(0, 2, 0) end)
PH.at(25, function() rigid.Enabled = false end)
PH.at(55, function() rigid.Enabled = true end)

PH.run()
