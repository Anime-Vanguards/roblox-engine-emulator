-- physics: frames=130 context=server tags=sleep,wake,vector-force,movers
-- A sleeping box carries a zero VectorForce; at PH75 the force becomes half the box's weight sideways, above Plastic's friction limit.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(60, 2, 20), Position = V(0, -1, 0), Anchored = true })
local box = PH.part({ Name = "Box", Size = V(2, 2, 2), Position = V(0, 1, 0) })
local attachment = Instance.new("Attachment", box)
local force = Instance.new("VectorForce")
force.Attachment0 = attachment
force.RelativeTo = Enum.ActuatorRelativeTo.World
force.ApplyAtCenterOfMass = true
force.Force = Vector3.zero
force.Parent = box
PH.trace(box)

PH.at(74, function() PH.note("awake-before", workspace:GetNumAwakeParts()) end)
PH.at(75, function() force.Force = V(0.5 * box.AssemblyMass * workspace.Gravity, 0, 0) end)
PH.at(77, function() PH.note("awake-after", workspace:GetNumAwakeParts()) end)

PH.run()
