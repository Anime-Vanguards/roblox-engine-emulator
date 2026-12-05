-- physics: frames=150 context=server tags=movers,legacy-movers,body-thrust,friction
-- Legacy BodyThrust pushes from points off the centre. A 4 x 1 x 2 sled on a floor has a thrust of 600 along its length applied 1.5 studs to one side, so it drives forward and turns; at PH60 the thrust moves to the centre and at PH100 it is destroyed. A second block in the air, with no gravity on it from a BodyForce, gets a sideways thrust at a corner and tumbles.
local V = Vector3.new
workspace.Gravity = 196.2
PH.part({ Name = "Floor", Size = V(120, 2, 120), CFrame = CFrame.new(0, -1, 0), Anchored = true })
local sled = PH.part({ Name = "Sled", Size = V(4, 1, 2), CFrame = CFrame.new(0, 0.5, 0) })
local thrust = Instance.new("BodyThrust")
thrust.Force = V(600, 0, 0)
thrust.Location = V(0, 0, 1.5)
thrust.Parent = sled
PH.trace(sled)
PH.at(60, function() thrust.Location = V() end)
PH.at(100, function() thrust:Destroy() end)
local block = PH.part({ Name = "Floater", Size = V(2, 2, 2), CFrame = CFrame.new(0, 30, 20) })
local hold = Instance.new("BodyForce")
hold.Force = V(0, block.AssemblyMass * workspace.Gravity, 0)
hold.Parent = block
local spin = Instance.new("BodyThrust")
spin.Force = V(0, 0, 40)
spin.Location = V(1, 1, 0)
spin.Parent = block
PH.trace(block)
PH.run()
