-- physics: frames=60 context=server tags=pivot,edit,free-flight
-- A falling bar with a PivotOffset at one end is turned 90 degrees about that pivot with PivotTo during flight.
local V = Vector3.new
local bar = PH.part({ Name = "Bar", Size = V(6, 1, 1), Position = V(0, 40, 0), CanCollide = false })
bar.PivotOffset = CFrame.new(3, 0, 0)
PH.trace(bar)
PH.at(2, function() bar.AssemblyLinearVelocity = V(0, 0, 3) end)
PH.at(15, function() bar:PivotTo(bar:GetPivot() * CFrame.Angles(0, math.pi / 2, 0)) end)

PH.run()
