-- physics: frames=120 context=client tags=client,linear-velocity,movers,plane
-- A playing client's local box is driven across a local floor by a Plane-mode LinearVelocity with a 300 force limit.
local V = Vector3.new
PH.part({ Name = "Floor", Size = V(80, 2, 80), Position = V(0, -1, 0), Anchored = true })
local box = PH.part({ Name = "Box", Size = V(2, 2, 2), Position = V(0, 1, 0) })
local attachment = Instance.new("Attachment", box)
local mover = Instance.new("LinearVelocity")
mover.Attachment0 = attachment
mover.RelativeTo = Enum.ActuatorRelativeTo.World
mover.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
mover.PrimaryTangentAxis = V(1, 0, 0)
mover.SecondaryTangentAxis = V(0, 0, 1)
mover.PlaneVelocity = Vector2.new(8, 4)
mover.MaxForce = 300
mover.Parent = box
PH.trace(box)

PH.run()
