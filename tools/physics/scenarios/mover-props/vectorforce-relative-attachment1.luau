-- physics: frames=120 context=server tags=vector-force,movers,relative-to,torque
-- A floating box carries a VectorForce relative to Attachment1 on a turning anchored part, and a Torque relative to its own Attachment0.
local V = Vector3.new

workspace.Gravity = 0
local frame = PH.part({ Name = "Frame", Size = V(1, 1, 1), Position = V(0, 40, 0), Anchored = true, CanCollide = false })
local box = PH.part({ Name = "Box", Size = V(2, 2, 2), Position = V(0, 30, 0), CanCollide = false })
local a0 = Instance.new("Attachment", box)
local a1 = Instance.new("Attachment", frame)
local force = Instance.new("VectorForce")
force.Attachment0, force.Attachment1 = a0, a1
force.RelativeTo = Enum.ActuatorRelativeTo.Attachment1
force.ApplyAtCenterOfMass = true
force.Force = V(40, 0, 0)
force.Parent = box
local torque = Instance.new("Torque")
torque.Attachment0 = a0
torque.RelativeTo = Enum.ActuatorRelativeTo.Attachment0
torque.Torque = V(0, 0, 5)
torque.Parent = box
PH.trace(box)
PH.at(40, function() frame.CFrame = frame.CFrame * CFrame.Angles(0, math.pi / 2, 0) end)

PH.run()
