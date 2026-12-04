-- physics: frames=120 context=server tags=linear-velocity,movers,relative-to,per-axis
-- A spinning floating box keeps a LinearVelocity relative to its own Attachment0 (Vector mode, PerAxis MaxAxesForce), so its world velocity turns with it.
local V = Vector3.new

workspace.Gravity = 0
local box = PH.part({ Name = "Box", Size = V(2, 2, 2), Position = V(0, 30, 0), CanCollide = false })
local attachment = Instance.new("Attachment", box)
local mover = Instance.new("LinearVelocity")
mover.Attachment0 = attachment
mover.RelativeTo = Enum.ActuatorRelativeTo.Attachment0
mover.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
mover.VectorVelocity = V(6, 0, 0)
mover.ForceLimitMode = Enum.ForceLimitMode.PerAxis
mover.MaxAxesForce = V(500, 50, 500)
mover.Parent = box
PH.trace(box)
PH.at(5, function() box.AssemblyAngularVelocity = V(0, 2, 0) end)

PH.run()
