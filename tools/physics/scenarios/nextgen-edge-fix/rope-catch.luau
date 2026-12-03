-- physics: frames=3 context=server tags=startup,solver,rope
-- Send a box through the final 0.2 studs of rope slack and record the first catch.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

local base = PH.part({
	Name = "Base",
	Size = Vector3.new(1, 1, 1),
	Position = Vector3.new(0, 30, 0),
	Anchored = true,
	CanCollide = false,
})

local body = PH.part({
	Name = "Box",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 24.2, 0),
	CanCollide = false,
})

local fixed = Instance.new("Attachment", base)
local moving = Instance.new("Attachment", body)
local rope = Instance.new("RopeConstraint")
rope.Attachment0 = fixed
rope.Attachment1 = moving
rope.Length = 6
rope.Parent = base

PH.trace(body)

PH.at(2, function()
	body.AssemblyLinearVelocity = Vector3.new(0, -18, 0)
end)

PH.run()
