-- physics: frames=44 context=server tags=rope,edit
-- Shorten a slack rope during a fall, then lengthen it again after it catches the body.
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

PH.at(10, function()
	rope.Length = 8
end)

PH.at(22, function()
	rope.Length = 22
end)

PH.run()
