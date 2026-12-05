-- physics: frames=120 context=server tags=measurement,skateboard-platform,legacy,friction
-- SkateboardPlatform boards (2 x 1 x 4) resting on a floor, 15 studs apart, against plain Parts. At PH10 one board and one Part get 25 studs/s along +Z, an upside-down board gets the same push, one board gets Throttle = 1 and one Steer = 1 (with no one on it), and one board is left alone. A board and a Part also rest on a 25-degree slope.
local V = Vector3.new
workspace.Gravity = 196.2
PH.part({ Name = "Floor", Size = V(200, 2, 200), CFrame = CFrame.new(0, -1, 0), Anchored = true })
local x = -75
local function lane(name, props)
	props.Name = name
	props.Size = V(2, 1, 4)
	props.CFrame = CFrame.new(x, 0.5, 0) * (props.CFrame or CFrame.identity)
	x += 15
	local p = PH.part(props)
	PH.trace(p)
	return p
end
local resting = lane("BoardResting", { ClassName = "SkateboardPlatform" })
local pushed = lane("BoardPushed", { ClassName = "SkateboardPlatform" })
local part = lane("PartPushed", {})
local flipped = lane("BoardUpsideDownPushed", { ClassName = "SkateboardPlatform", CFrame = CFrame.Angles(0, 0, math.pi) })
local throttle = lane("BoardThrottle", { ClassName = "SkateboardPlatform" })
local steer = lane("BoardSteer", { ClassName = "SkateboardPlatform" })
PH.at(10, function()
	for _, p in { pushed, part, flipped } do p.AssemblyLinearVelocity = V(0, 0, 25) end
	throttle.Throttle = 1
	steer.Steer = 1
end)
local slope = CFrame.new(0, 0, 60) * CFrame.Angles(math.rad(25), 0, 0)
PH.part({ Name = "Slope", Size = V(60, 1, 40), CFrame = slope, Anchored = true })
for i, class in { "SkateboardPlatform", "Part" } do
	PH.trace(PH.part({ ClassName = class, Name = class .. "OnSlope", Size = V(2, 1, 4), CFrame = slope * CFrame.new((i - 1.5) * 20, 1, 0) }))
end
PH.run()
