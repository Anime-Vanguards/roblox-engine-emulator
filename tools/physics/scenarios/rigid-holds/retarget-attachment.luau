-- physics: frames=110 context=server tags=rigid-constraint,attachments,mutation,effects
-- A RigidConstraint is re-pointed by script. A non-colliding 2 x 1 x 1 piece is held under anchored post A. At PH30 Attachment0 is set to post B's attachment, 10 studs away, and the piece snaps across. At PH60 Attachment0 is set to nil and the piece falls. At PH75 it is set back to post A's attachment, pulling the falling piece back up.
local V = Vector3.new
workspace.Gravity = 196.2
local function post(name, x)
	local p = PH.part({ Name = name, Size = V(1, 4, 1), CFrame = CFrame.new(x, 12, 0), Anchored = true })
	local a = Instance.new("Attachment")
	a.CFrame = CFrame.new(0, -3, 0) * CFrame.Angles(0, 0, 0.3)
	a.Parent = p
	return a
end
local atA, atB = post("PostA", -5), post("PostB", 5)
local piece = PH.part({ Name = "Piece", Size = V(2, 1, 1), CFrame = CFrame.new(-5, 9, 0) * CFrame.Angles(0, 0, 0.3) * CFrame.new(0.5, 0, 0), CanCollide = false })
local a1 = Instance.new("Attachment")
a1.CFrame = CFrame.new(-0.5, 0, 0)
a1.Parent = piece
local rigid = Instance.new("RigidConstraint")
rigid.Attachment0, rigid.Attachment1 = atA, a1
rigid.Parent = piece
PH.trace(piece)
PH.at(30, function() rigid.Attachment0 = atB end)
PH.at(60, function() rigid.Attachment0 = nil end)
PH.at(75, function() rigid.Attachment0 = atA end)
PH.run()
