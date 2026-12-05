-- physics: frames=100 context=server tags=rigid-constraint,effects,scripted-cframe,mutation,destroy
-- Three non-colliding pieces are held by RigidConstraints to an anchored carrier that script moves 0.5 studs a frame (30 studs/s) along X while rising and turning. Each piece is let go a different way, as an effect's cleanup would: at PH40 its RigidConstraint is destroyed; at PH50 its attachment is destroyed; at PH60 its constraint is disabled. Each released piece flies on with whatever velocity it had.
local V = Vector3.new
workspace.Gravity = 196.2
local carrier = PH.part({ Name = "Carrier", Size = V(2, 1, 6), CFrame = CFrame.new(0, 10, 0), Anchored = true, CanCollide = false })
local pieces = {}
for k = 1, 3 do
	local z = (k - 2) * 2
	local piece = PH.part({ Name = "Piece" .. k, Size = V(1, 1, 1), CFrame = CFrame.new(0, 11.5, z), CanCollide = false })
	local a0 = Instance.new("Attachment")
	a0.CFrame = CFrame.new(0, 1.5, z)
	a0.Parent = carrier
	local a1 = Instance.new("Attachment")
	a1.Parent = piece
	local rigid = Instance.new("RigidConstraint")
	rigid.Attachment0, rigid.Attachment1 = a0, a1
	rigid.Parent = piece
	pieces[k] = { rigid = rigid, a1 = a1 }
	PH.trace(piece)
end
for frame = 1, 99 do
	PH.at(frame, function()
		carrier.CFrame = CFrame.new(0.5 * frame, 10 + 0.1 * frame, 0) * CFrame.Angles(0, 0.02 * frame, 0)
	end)
end
PH.at(40, function() pieces[1].rigid:Destroy() end)
PH.at(50, function() pieces[2].a1:Destroy() end)
PH.at(60, function() pieces[3].rigid.Enabled = false end)
PH.run()
