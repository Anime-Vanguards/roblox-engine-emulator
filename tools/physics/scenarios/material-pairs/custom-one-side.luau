-- physics: frames=120 context=server tags=custom-properties,friction,restitution,pairs
-- Custom physical properties on one side only: a fully elastic ball drops on default Plastic, and a frictionless box slides on default Plastic.
local V = Vector3.new

PH.part({ Name = "Pad", Size = V(6, 2, 6), Position = V(-10, -1, 0), Anchored = true })
local ball = PH.part({ Name = "Ball", Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Position = V(-10, 11, 0), CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.3, 1, 1, 1) })
PH.trace(ball)
PH.part({ Name = "Track", Size = V(60, 2, 6), Position = V(25, -1, 0), Anchored = true })
local box = PH.part({ Name = "Box", Size = V(2, 2, 2), Position = V(5, 1, 0), CustomPhysicalProperties = PhysicalProperties.new(0.7, 0, 0.5, 1, 1) })
PH.trace(box)
PH.at(10, function() box.AssemblyLinearVelocity = V(15, 0, 0) end)

PH.run()
