-- physics: frames=90 context=server tags=measurement,skateboard-platform,legacy,steer
-- Unoccupied SkateboardPlatform boards (2 x 1 x 4) falling at Gravity 10, slow enough to stay under every speed band, 30 studs apart. At PH10 they get Steer 1, -1 and 0.5 (an int property: the note shows what it stores), a sequence 1 / -1 / 0 at PH10 / PH40 / PH70, Steer 1 on a board spinning about Y at 5 rad/s and about X at 3 rad/s next to the same spins with no Steer, Steer 1 on a board tilted 30 degrees about Z, on a density-5 board and a 4 x 1 x 8 board, and Throttle 1. One board gets no input. With no floor there is no friction to amplify noise, so the takes show whether Steer's turn is deterministic.
local V = Vector3.new
workspace.Gravity = 10
local x = 0
local boards = {}
local function lane(name, props)
	props.ClassName = props.ClassName or "SkateboardPlatform"
	props.Name = name
	props.Size = props.Size or V(2, 1, 4)
	props.CFrame = CFrame.new(x, 300, 0) * (props.CFrame or CFrame.identity)
	x += 30
	local spin = props.Spin
	props.Spin = nil
	local p = PH.part(props)
	if spin then p.AssemblyAngularVelocity = spin end
	PH.trace(p)
	boards[name] = p
	return p
end
lane("Idle", {})
lane("Steer1", {})
lane("SteerMinus1", {})
lane("SteerHalf", {})
lane("SteerSequence", {})
lane("Steer1SpinY", { Spin = V(0, 5, 0) })
lane("SpinY", { Spin = V(0, 5, 0) })
lane("Steer1SpinX", { Spin = V(3, 0, 0) })
lane("SpinX", { Spin = V(3, 0, 0) })
lane("Steer1TiltZ30", { CFrame = CFrame.Angles(0, 0, math.rad(30)) })
lane("Steer1Heavy", { CustomPhysicalProperties = PhysicalProperties.new(5, 0.3, 0.5) })
lane("Steer1Long", { Size = V(4, 1, 8) })
lane("ThrottleAir", {})
PH.at(10, function()
	for _, name in { "Steer1", "SteerSequence", "Steer1SpinY", "Steer1SpinX", "Steer1TiltZ30", "Steer1Heavy", "Steer1Long" } do
		boards[name].Steer = 1
	end
	boards.SteerMinus1.Steer = -1
	boards.SteerHalf.Steer = 0.5
	boards.ThrottleAir.Throttle = 1
	PH.note("SteerHalf.Steer", boards.SteerHalf.Steer)
	PH.note("StickyWheels", boards.Steer1.StickyWheels)
end)
PH.at(40, function() boards.SteerSequence.Steer = -1 end)
PH.at(70, function() boards.SteerSequence.Steer = 0 end)
PH.run()
