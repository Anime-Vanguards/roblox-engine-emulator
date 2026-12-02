-- physics: frames=8 context=server tags=measurement,reads,hinge,prismatic,cylindrical studio-version=0.747
-- Sample the joint coordinates immediately after each edit, before physics can move either endpoint.
local group = Instance.new("Folder", workspace)
local base = PH.part({ Name = "Reference", Anchored = true, CanCollide = false, CFrame = CFrame.new(0, 40, 0) }, group)
local block = PH.part({ Name = "Block", Anchored = true, CanCollide = false, CFrame = base.CFrame }, group)
local first, second = Instance.new("Attachment", base), Instance.new("Attachment", block)
local hinge = Instance.new("HingeConstraint")
local slider = Instance.new("PrismaticConstraint")
local cylinder = Instance.new("CylindricalConstraint")
cylinder.InclinationAngle = 30
local joints = { hinge, slider, cylinder }
local other = PH.part({ Name = "Free", CanCollide = false, CFrame = CFrame.new(12, 40, 0) }, group)
other:SetNetworkOwner(nil)
local fresh = Instance.new("HingeConstraint")
fresh.Attachment0 = Instance.new("Attachment", base)
fresh.Attachment1 = Instance.new("Attachment", other)
fresh.Attachment0.Position = Vector3.new(12, 0, 0)
fresh.Parent = group
PH.note("new-free-active", fresh.Active)
local function sample(label)
	PH.note(label .. "-hinge", hinge.CurrentAngle)
	PH.note(label .. "-slide", slider.CurrentPosition)
	PH.note(label .. "-cylinder-angle", cylinder.CurrentAngle)
	PH.note(label .. "-cylinder-slide", cylinder.CurrentPosition)
	PH.note(label .. "-active", hinge.Active)
end
PH.trace(base, "reference")
sample("empty")
for _, joint in joints do joint.Attachment0, joint.Attachment1, joint.Parent = first, second, group end
PH.at(1, function()
	first.CFrame = CFrame.Angles(0, 0, math.rad(25))
	block.CFrame = base.CFrame * first.CFrame * CFrame.new(3, -1, 0) * CFrame.Angles(math.rad(125), math.rad(35), math.rad(-20))
	sample("anchored")
	for _, joint in joints do joint.Enabled = false end
	second.CFrame = CFrame.Angles(math.rad(30), 0, 0)
	sample("disabled")
end)
PH.at(2, function()
	for _, joint in joints do joint.Attachment1 = nil end
	sample("missing-second")
	for _, joint in joints do joint.Attachment0, joint.Attachment1 = nil, second end
	sample("missing-first")
	for _, joint in joints do joint.Attachment0, joint.Attachment1, joint.Parent = first, second, nil end
	sample("unparented")
end)
PH.at(3, function()
	for _, joint in joints do joint.Parent = group end
	block.Anchored = false
	block:SetNetworkOwner(nil)
	hinge.Enabled = true
	sample("one-free")
end)
PH.at(4, function()
	PH.note("one-free-next", hinge.Active)
	PH.note("fresh-next", fresh.Active)
	hinge.Enabled = false
	PH.note("disabled-now", hinge.Active)
	hinge.Enabled = true
	PH.note("reenabled-now", hinge.Active)
end)
PH.at(5, function()
	PH.note("reenabled-next", hinge.Active)
	hinge.Attachment1 = nil
	PH.note("cleared-now", hinge.Active)
	hinge.Attachment1 = second
	PH.note("restored-now", hinge.Active)
end)
PH.at(6, function()
	PH.note("restored-next", hinge.Active)
	block.Anchored = true
	PH.note("reanchored-now", hinge.Active)
end)
PH.at(7, function() PH.note("reanchored-next", hinge.Active) end)
PH.run(8)
group:Destroy()
