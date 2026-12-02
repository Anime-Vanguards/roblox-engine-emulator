-- physics: frames=12 context=server tags=measurement,animation,attachments,joint-list studio-version=0.747
-- Read both animation attachment frames before stepping and as their parts re-enter the world.
local group = Instance.new("Folder", workspace)
local function part(name, x)
    return PH.part({ Name = name, Anchored = true, Position = Vector3.new(x, 100, 0), CanCollide = false }, group)
end
local function attachment(parent, x)
    local a = Instance.new("Attachment")
    a.Position, a.Parent = Vector3.xAxis * x, parent
    return a
end
local a, b = part("A", 0), part("B", 8)
local u, v = attachment(a, 2), attachment(b, -1)
local drive = Instance.new("AnimationConstraint")
drive.Attachment0, drive.Attachment1, drive.Parent = u, v, group
local function names(parts)
    local list = {}
    for _, item in parts do table.insert(list, item.Name) end
    return table.concat(list, ",")
end
local function read(label)
    PH.note(label, string.format("%s %s %.6g %.6g %s", tostring(drive.Part0), tostring(drive.Part1), drive.C0.X, drive.C1.X, tostring(drive.Active)))
end
read("created")
PH.at(2, function()
    u.Position = Vector3.xAxis * 3
    read("edited")
end)
PH.at(3, function()
    drive.Enabled = false
    read("disabled")
end)
PH.at(4, function()
    drive.Attachment1 = nil
    read("one-end")
end)
PH.at(5, function()
    local bone = Instance.new("Bone", b)
    bone.Position = Vector3.xAxis * 4
    v.Parent = bone
    drive.Attachment1 = v
    read("nested")
end)
local rope, hinge = Instance.new("RopeConstraint"), Instance.new("HingeConstraint")
rope.Name, rope.Attachment0, rope.Attachment1, rope.Parent = "Rope", u, attachment(b, 0), group
hinge.Name, hinge.Attachment0, hinge.Attachment1, hinge.Parent = "Hinge", u, attachment(b, 0), a
local weld, rotation = Instance.new("Weld"), Instance.new("Rotate")
weld.Name, weld.Part0, weld.Part1, weld.Parent = "Weld", a, b, group
rotation.Name, rotation.Part0, rotation.Part1, rotation.Parent = "Rotate", a, b, a
local nested = Instance.new("BallSocketConstraint")
nested.Name, nested.Attachment0, nested.Attachment1, nested.Parent = "Nested", u, v, group
PH.at(6, function()
    PH.note("initial-list", names(a:GetJoints()))
    a.Parent = nil
    a.Parent = group
    PH.note("part-returns", names(a:GetJoints()))
end)
PH.at(7, function()
    rotation.Parent = group
    a.Parent = nil
    a.Parent = group
    PH.note("external-rotate", names(a:GetJoints()))
end)
PH.at(8, function()
    local torsion = Instance.new("TorsionSpringConstraint")
    torsion.LimitEnabled = true
    PH.note("legacy-write", tostring(torsion.LimitsEnabled))
    torsion.LimitsEnabled = false
    PH.note("modern-write", tostring(torsion.LimitEnabled))
    torsion:Destroy()
end)
PH.trace(a, "reference")
PH.run(12)
group:Destroy()
