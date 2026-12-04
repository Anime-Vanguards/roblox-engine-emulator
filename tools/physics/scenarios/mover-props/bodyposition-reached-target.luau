-- physics: frames=150 context=server tags=body-position,legacy,movers,events
-- A floating box under a legacy BodyPosition moves to a goal 8 studs away; ReachedTarget firings and GetLastForce are recorded.
local V = Vector3.new

local box = PH.part({ Name = "Box", Size = V(2, 2, 2), Position = V(0, 20, 0), CanCollide = false })
local mover = Instance.new("BodyPosition")
mover.MaxForce = V(4000, 4000, 4000)
mover.P = 3000
mover.D = 500
mover.Position = box.Position
mover.Parent = box
PH.trace(box)
PH.watch(mover.ReachedTarget, "reached")
PH.at(20, function() mover.Position = box.Position + V(8, 0, 0) end)
PH.at(40, function() PH.note("last-force", tostring(mover:GetLastForce())) end)

PH.run()
