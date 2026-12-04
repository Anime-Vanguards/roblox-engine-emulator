-- physics: frames=30 context=server tags=contact,overlap,penetration,resize,movers,edit,alignposition
-- Goal-error gate of a soft AlignPosition's hold on a deep overlap (MOVERS-O, follow-up to align-hold-release): nine 2-stud concrete blocks rest on a rubber floor (gravity 96), each alone in its lane under a OneAttachment, non-rigid AlignPosition (MaxForce 2000, Responsiveness 10) whose goal sits a set distance below the start position, so each block rests pressed toward its goal. At PH20 each is resized taller about its centre, pushing its bottom 2.05 studs into the floor. Lanes by goal offset in thousandths of a stud: Off000 (control), Off002, Off004, Off006, Off008, Off010, Off013, Off016, Off020.
local V = Vector3.new
workspace.Gravity = 96
PH.part({ Name = "Floor", Size = V(160, 1, 30), CFrame = CFrame.new(0, -0.5, 0), Anchored = true, Material = Enum.Material.Rubber })
local offsets = { 0, 2, 4, 6, 8, 10, 13, 16, 20 }
local bodies = {}
local x = -64
for _, milli in offsets do
	local body = PH.part({ Name = string.format("Off%03d", milli), Material = Enum.Material.Concrete })
	body.Size = V(2, 2, 2)
	body.CFrame = CFrame.new(x, 1, 0)
	body:SetNetworkOwner(nil)
	local c = Instance.new("AlignPosition")
	c.Attachment0 = Instance.new("Attachment", body)
	c.Mode = Enum.PositionAlignmentMode.OneAttachment
	c.Position = body.Position - V(0, milli / 1000, 0)
	c.RigidityEnabled = false
	c.MaxForce = 2000
	c.Responsiveness = 10
	c.Parent = body
	PH.trace(body)
	table.insert(bodies, body)
	x += 16
end
PH.at(20, function()
	for _, body in bodies do body.Size = V(2, 2 + 2 * 2.05, 2) end
end)
PH.run()
