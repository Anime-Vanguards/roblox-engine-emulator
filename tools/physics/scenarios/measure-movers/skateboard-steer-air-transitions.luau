-- physics: frames=100 context=server tags=measurement,skateboard-platform,legacy,steer
-- Heavy unoccupied SkateboardPlatform boards (4 x 1 x 8, density 5) falling at Gravity 10, 40 studs apart, testing Steer's changes of value. One goes from Steer 1 to 2 at PH40 and one from 2 to 1. One gets Steer 1 at PH10 and 0 at PH20, so its turn target walks back to 0 by about PH35; at PH60 it and an untouched board get a spin of 2 rad/s about Y, which shows whether the controller still holds the board at 0. One gets Steer 1 again at PH40 (no change of value), and one goes from Steer -1 to 0 at PH20 and to -1 again at PH70.
local V = Vector3.new
workspace.Gravity = 10
local x = 0
local boards = {}
local function lane(name)
	local p = PH.part({ ClassName = "SkateboardPlatform", Name = name, Size = V(4, 1, 8), CFrame = CFrame.new(x, 300, 0),
		CustomPhysicalProperties = PhysicalProperties.new(5, 0.3, 0.5) })
	x += 40
	PH.trace(p)
	boards[name] = p
end
lane("Steer1To2")
lane("Steer2To1")
lane("Steer1To0Kick")
lane("IdleKick")
lane("Steer1Again")
lane("SteerMinus1To0ToMinus1")
PH.at(10, function()
	boards.Steer1To2.Steer = 1
	boards.Steer2To1.Steer = 2
	boards.Steer1To0Kick.Steer = 1
	boards.Steer1Again.Steer = 1
	boards.SteerMinus1To0ToMinus1.Steer = -1
end)
PH.at(20, function()
	boards.Steer1To0Kick.Steer = 0
	boards.SteerMinus1To0ToMinus1.Steer = 0
end)
PH.at(40, function()
	boards.Steer1To2.Steer = 2
	boards.Steer2To1.Steer = 1
	boards.Steer1Again.Steer = 1
end)
PH.at(60, function()
	boards.Steer1To0Kick.AssemblyAngularVelocity = V(0, 2, 0)
	boards.IdleKick.AssemblyAngularVelocity = V(0, 2, 0)
end)
PH.at(70, function() boards.SteerMinus1To0ToMinus1.Steer = -1 end)
PH.run()
