-- physics: frames=3 context=client tags=client,geometry,contact
-- Record the last airborne sample, the thin cylinder crossing the floor, and its rebound.

PH.part({
	Name = "Support",
	Size = Vector3.new(40, 2, 24),
	Position = Vector3.new(0, -1, 0),
	Anchored = true,
})

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(0.001, 1, 1),
	Position = Vector3.new(0, 3, 0),
	Shape = Enum.PartType.Cylinder,
})

-- Eight falling steps preserve the approach speed and the solver rate at impact.
local post = game:GetService("RunService").PostSimulation
for _ = 1, 8 do
	post:Wait()
end

PH.trace(body)

PH.run()
