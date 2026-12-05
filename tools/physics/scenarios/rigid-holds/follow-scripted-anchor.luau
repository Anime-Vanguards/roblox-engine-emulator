-- physics: frames=120 context=server tags=rigid-constraint,effects,scripted-cframe,attachments
-- Effect pieces held to a script-driven anchor by RigidConstraints. The anchor is an anchored, non-colliding 1-stud part whose CFrame is written every frame around a 6-stud circle while it turns. Three unanchored, non-colliding pieces follow it through offset, turned attachments: a 4 x 0.2 x 0.2 rod, a massless 2 x 2 x 0.05 card and a 1-stud ball.
local V = Vector3.new
workspace.Gravity = 196.2
local anchor = PH.part({ Name = "Anchor", Size = V(1, 1, 1), CFrame = CFrame.new(6, 10, 0), Anchored = true, CanCollide = false })
local function hold(name, props, at, angles)
	props.Name, props.CanCollide = name, false
	props.CFrame = CFrame.new(6, 10, 0) * at
	local piece = PH.part(props)
	local a0 = Instance.new("Attachment")
	a0.CFrame = at * angles
	a0.Parent = anchor
	local a1 = Instance.new("Attachment")
	a1.CFrame = angles
	a1.Parent = piece
	local rigid = Instance.new("RigidConstraint")
	rigid.Attachment0, rigid.Attachment1 = a0, a1
	rigid.Parent = piece
	PH.trace(piece)
end
hold("Rod", { Size = V(4, 0.2, 0.2) }, CFrame.new(0, 0, -2.5), CFrame.Angles(0, 0.4, 0))
hold("Card", { Size = V(2, 2, 0.05), Massless = true }, CFrame.new(0, 2, 0), CFrame.Angles(0.3, 0, 0.2))
hold("Orb", { Shape = Enum.PartType.Ball, Size = V(1, 1, 1) }, CFrame.new(2, -1, 1), CFrame.identity)
for frame = 1, 119 do
	PH.at(frame, function()
		local t = frame / 60
		anchor.CFrame = CFrame.new(6 * math.cos(2 * t), 10 + math.sin(3 * t), 6 * math.sin(2 * t)) * CFrame.Angles(0, -2 * t, 0.5 * math.sin(4 * t))
	end)
end
PH.run()
