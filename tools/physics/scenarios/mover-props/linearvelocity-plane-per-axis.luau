-- physics: frames=120 context=server tags=linear-velocity,movers,plane,per-axis
-- A box on a floor is driven in the horizontal plane by LinearVelocity Plane mode with PerAxis MaxPlanarAxesForce (60 on one tangent, unlimited on the other).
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
mover.PlaneVelocity = Vector2.new(8, 8)
mover.ForceLimitMode = Enum.ForceLimitMode.PerAxis
mover.MaxPlanarAxesForce = Vector2.new(60, math.huge)
mover.Parent = box
PH.trace(box)

PH.run()
