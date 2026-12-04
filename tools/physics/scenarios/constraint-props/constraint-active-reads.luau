-- physics: frames=60 context=server tags=hinge,constraint,active,attachments
-- A hinge's Active flag is read as its parts go from both anchored, to one free, to Enabled false, to a missing Attachment1.
local V = Vector3.new

local a = PH.part({ Name = "A", Size = V(1, 1, 1), Position = V(0, 20, 0), Anchored = true, CanCollide = false })
local b = PH.part({ Name = "B", Size = V(4, 1, 1), Position = V(2.5, 20, 0), Anchored = true, CanCollide = false })
local a0 = Instance.new("Attachment", a)
local a1 = Instance.new("Attachment", b)
a1.Position = V(-2.5, 0, 0)
local hinge = Instance.new("HingeConstraint")
hinge.Attachment0, hinge.Attachment1 = a0, a1
hinge.Parent = a
PH.trace(b)

local function read(label)
	PH.note(label, tostring(hinge.Active))
end
PH.at(1, function() read("both-anchored") end)
PH.at(5, function() b.Anchored = false end)
PH.at(7, function() read("one-free") end)
PH.at(20, function() hinge.Enabled = false end)
PH.at(22, function() read("disabled") end)
PH.at(30, function()
	hinge.Enabled = true
	hinge.Attachment1 = nil
end)
PH.at(32, function() read("no-attachment") end)

PH.run()
