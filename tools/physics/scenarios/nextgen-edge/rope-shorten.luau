-- physics: frames=3 context=server tags=rope,edit
-- Measure the first correction after shortening a slack rope past its current separation.
game:GetService("Players").CharacterAutoLoads = false

local anchor = PH.part({
	Name = "Anchor",
	Size = Vector3.new(1, 1, 1),
	Position = Vector3.new(0, 70, 0),
	Anchored = true,
	CanCollide = false,
})

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 60, 0),
	CanCollide = false,
})

local upper = Instance.new("Attachment", anchor)
local lower = Instance.new("Attachment", body)
local rope = Instance.new("RopeConstraint")
rope.Attachment0 = upper
rope.Attachment1 = lower
rope.Length = 30
rope.Parent = anchor

PH.trace(body)

PH.at(2, function()
	rope.Length = 8
end)

PH.run()
