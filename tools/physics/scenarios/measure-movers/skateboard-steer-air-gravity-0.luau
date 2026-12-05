-- physics: frames=90 context=server tags=measurement,skateboard-platform,legacy,steer
-- Unoccupied SkateboardPlatform boards (2 x 1 x 4) floating at Gravity 0, 30 studs apart. At PH10 they get Steer 1 and -1, Steer 1 on a board spinning about Y at 5 rad/s next to the same spin with no Steer, and Throttle 1. One board gets no input. Together with skateboard-steer-air this tells whether Steer's turn scales with gravity.
local V = Vector3.new
workspace.Gravity = 0
local x = 0
local boards = {}
local function lane(name, spin)
	local p = PH.part({ ClassName = "SkateboardPlatform", Name = name, Size = V(2, 1, 4), CFrame = CFrame.new(x, 300, 0) })
	x += 30
	if spin then p.AssemblyAngularVelocity = spin end
	PH.trace(p)
	boards[name] = p
end
lane("Idle")
lane("Steer1")
lane("SteerMinus1")
lane("Steer1SpinY", V(0, 5, 0))
lane("SpinY", V(0, 5, 0))
lane("ThrottleAir")
PH.at(10, function()
	boards.Steer1.Steer = 1
	boards.Steer1SpinY.Steer = 1
	boards.SteerMinus1.Steer = -1
	boards.ThrottleAir.Throttle = 1
end)
PH.run()
