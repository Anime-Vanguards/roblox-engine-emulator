-- physics: frames=150 context=server tags=measurement,skateboard-platform,legacy,steer
-- Heavy unoccupied SkateboardPlatform boards (4 x 1 x 8 at density 5, one at density 20) falling at Gravity 10, 40 studs apart. Their inertia keeps Steer's turn controller from overshooting, so the takes show the turn rate it aims for. At PH10 they get Steer 1, -1 and 2, a sequence 1 / -1 / 0 / 1 at PH10 / PH50 / PH90 / PH120, Steer 1 on a board spinning about Y at 2 rad/s and on a board tilted 30 degrees about Z. One board gets no input.
local V = Vector3.new
workspace.Gravity = 10
local x = 0
local boards = {}
local function lane(name, density, cf, spin)
	local p = PH.part({ ClassName = "SkateboardPlatform", Name = name, Size = V(4, 1, 8), CFrame = CFrame.new(x, 300, 0) * (cf or CFrame.identity),
		CustomPhysicalProperties = PhysicalProperties.new(density or 5, 0.3, 0.5) })
	x += 40
	if spin then p.AssemblyAngularVelocity = spin end
	PH.trace(p)
	boards[name] = p
end
lane("Idle")
lane("Steer1")
lane("SteerMinus1")
lane("Steer2")
lane("SteerSequence")
lane("Steer1SpinY", nil, nil, V(0, 2, 0))
lane("Steer1TiltZ30", nil, CFrame.Angles(0, 0, math.rad(30)))
lane("Steer1Density20", 20)
PH.at(10, function()
	for _, name in { "Steer1", "SteerSequence", "Steer1SpinY", "Steer1TiltZ30", "Steer1Density20" } do
		boards[name].Steer = 1
	end
	boards.SteerMinus1.Steer = -1
	boards.Steer2.Steer = 2
	PH.note("Steer2.Steer", boards.Steer2.Steer)
end)
PH.at(50, function() boards.SteerSequence.Steer = -1 end)
PH.at(90, function() boards.SteerSequence.Steer = 0 end)
PH.at(120, function() boards.SteerSequence.Steer = 1 end)
PH.run()
