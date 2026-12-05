-- physics: frames=60 context=server tags=measurement,skateboard-platform,legacy,steer
-- Unoccupied SkateboardPlatform boards (2 x 1 x 4) falling at Gravity 196.2, the floor scene's gravity, 30 studs apart. At PH10 they get Steer 1 and -1, and Steer 1 on a density-5 board. One board gets no input. The fall crosses the speed bands, so this scene compares Steer's turn with skateboard-floor's at the same gravity rather than fitting it.
local V = Vector3.new
workspace.Gravity = 196.2
local x = 0
local boards = {}
local function lane(name, density)
	local p = PH.part({ ClassName = "SkateboardPlatform", Name = name, Size = V(2, 1, 4), CFrame = CFrame.new(x, 1000, 0),
		CustomPhysicalProperties = density and PhysicalProperties.new(density, 0.3, 0.5) or nil })
	x += 30
	PH.trace(p)
	boards[name] = p
end
lane("Idle")
lane("Steer1")
lane("SteerMinus1")
lane("Steer1Heavy", 5)
PH.at(10, function()
	boards.Steer1.Steer = 1
	boards.Steer1Heavy.Steer = 1
	boards.SteerMinus1.Steer = -1
end)
PH.run()
