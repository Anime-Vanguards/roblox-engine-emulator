-- physics: frames=24 context=server tags=spin,rate
-- Set an isolated cuboid spinning at 46.5 rad/s around its long axis and sample its orientation.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(4, 1, 1),
	Position = Vector3.new(0, 60, 0),
	CanCollide = false,
})

PH.trace(body)

PH.at(5, function()
	body.AssemblyAngularVelocity = Vector3.new(46.5, 0, 0)
end)

PH.run()
