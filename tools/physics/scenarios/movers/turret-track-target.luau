-- physics: frames=180 context=server tags=movers,align-orientation,look-at,hinge,turret
-- A turret aims at a moving target: a head on a free HingeConstraint (vertical axis) over an anchored base, with a welded barrel, is turned by an AlignOrientation in PrimaryAxisLookAt mode whose LookAtPosition script sets every frame to an anchored target circling 20 studs away. At PH90 Responsiveness drops from 40 to 8 and MaxTorque to 2,000, so the turret lags.
local V = Vector3.new
workspace.Gravity = 196.2
local base = PH.part({ Name = "Base", Size = V(4, 2, 4), CFrame = CFrame.new(0, 1, 0), Anchored = true })
local head = PH.part({ Name = "Head", Size = V(3, 1.5, 3), CFrame = CFrame.new(0, 2.75, 0) })
local barrel = PH.part({ Name = "Barrel", Size = V(0.6, 0.6, 4), CFrame = CFrame.new(0, 2.75, -3.5), CanCollide = false })
local weld = Instance.new("WeldConstraint")
weld.Part0, weld.Part1 = head, barrel
weld.Parent = head
local b = Instance.new("Attachment")
b.CFrame = CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.pi / 2)
b.Parent = base
local h = Instance.new("Attachment")
h.CFrame = CFrame.new(0, -0.75, 0) * CFrame.Angles(0, 0, math.pi / 2)
h.Parent = head
local hinge = Instance.new("HingeConstraint")
hinge.Attachment0, hinge.Attachment1 = b, h
hinge.Parent = head
local aim = Instance.new("Attachment")
aim.Parent = head
local align = Instance.new("AlignOrientation")
align.Mode = Enum.OrientationAlignmentMode.OneAttachment
align.AlignType = Enum.AlignType.PrimaryAxisLookAt
align.Attachment0 = aim
align.Responsiveness = 40
align.MaxTorque = 100000
align.Parent = head
aim.Axis = V(0, 0, -1)
local target = PH.part({ Name = "Target", Size = V(2, 2, 2), CFrame = CFrame.new(20, 2.75, 0), Anchored = true, CanCollide = false })
align.LookAtPosition = target.Position
PH.trace(head)
PH.trace(barrel)
for frame = 1, 179 do
	PH.at(frame, function()
		local t = frame / 60
		target.CFrame = CFrame.new(20 * math.cos(1.5 * t), 2.75, -20 * math.sin(1.5 * t))
		align.LookAtPosition = target.Position
	end)
end
PH.at(90, function()
	align.Responsiveness = 8
	align.MaxTorque = 2000
end)
PH.run()
