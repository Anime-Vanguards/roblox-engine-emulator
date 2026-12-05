-- physics: frames=120 context=server tags=rigid-constraint,attachments,attachment-move,mutation
-- Attachments moved at runtime under a RigidConstraint. An unanchored 2-stud body is thrown with spin onto a floor, with a collidable 3 x 0.5 x 0.5 blade held off its side. Scripted writes: at PH20 the blade's attachment turns by -15 degrees about X; at PH45 it shifts 1 stud along the blade; at PH70 the body's attachment moves 1 stud up and turns 30 degrees about Y.
local V = Vector3.new
workspace.Gravity = 196.2
PH.part({ Name = "Floor", Size = V(60, 2, 60), CFrame = CFrame.new(0, -1, 0), Anchored = true })
local body = PH.part({ Name = "Body", Size = V(2, 2, 2), CFrame = CFrame.new(0, 8, 0) })
local blade = PH.part({ Name = "Blade", Size = V(3, 0.5, 0.5), CFrame = CFrame.new(2.5, 8, 0) })
local a0 = Instance.new("Attachment")
a0.CFrame = CFrame.new(1, 0, 0)
a0.Parent = body
local a1 = Instance.new("Attachment")
a1.CFrame = CFrame.new(-1.5, 0, 0)
a1.Parent = blade
local rigid = Instance.new("RigidConstraint")
rigid.Attachment0, rigid.Attachment1 = a0, a1
rigid.Parent = body
body.AssemblyLinearVelocity = V(6, 12, 3)
body.AssemblyAngularVelocity = V(0, 4, 2)
PH.trace(body)
PH.trace(blade)
PH.at(20, function() a1.CFrame = CFrame.new(-1.5, 0, 0) * CFrame.Angles(math.rad(-15), 0, 0) end)
PH.at(45, function() a1.CFrame = CFrame.new(-0.5, 0, 0) * CFrame.Angles(math.rad(-15), 0, 0) end)
PH.at(70, function() a0.CFrame = CFrame.new(1, 1, 0) * CFrame.Angles(0, math.rad(30), 0) end)
PH.run()
