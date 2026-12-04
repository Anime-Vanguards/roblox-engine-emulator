-- physics: frames=130 context=server tags=sleep,wake,linear-velocity,movers
-- A disabled LinearVelocity on a sleeping box is enabled at PH75 with a 5 stud/s target and a force limit.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(60, 2, 20), Position = V(0, -1, 0), Anchored = true })
local box = PH.part({ Name = "Box", Size = V(2, 2, 2), Position = V(0, 1, 0) })
local attachment = Instance.new("Attachment", box)
local mover = Instance.new("LinearVelocity")
mover.Attachment0 = attachment
mover.RelativeTo = Enum.ActuatorRelativeTo.World
mover.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
mover.VectorVelocity = V(5, 0, 0)
mover.MaxForce = 2000
mover.Enabled = false
mover.Parent = box
PH.trace(box)

PH.at(74, function() PH.note("awake-before", workspace:GetNumAwakeParts()) end)
PH.at(75, function() mover.Enabled = true end)
PH.at(77, function() PH.note("awake-after", workspace:GetNumAwakeParts()) end)

PH.run()
