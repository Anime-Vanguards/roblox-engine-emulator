-- physics: frames=8 context=server tags=measurement,hinge,ball-socket,universal,cadence studio-version=0.747
-- Signed gaps bracket the transition between coarse and fine stepping in a freely moving pivot.
game:GetService("Players").CharacterAutoLoads = false
workspace.Gravity = 96
local scene = Instance.new("Folder", workspace)
local row = 0
local function part(label, x, z)
    local p = PH.part({ Name = label, Position = Vector3.new(x, 48, z), Size = Vector3.one,
        CanCollide = false, CanTouch = false, CanQuery = true }, scene)
    p:SetNetworkOwner(nil)
    p.AssemblyLinearVelocity = Vector3.zAxis * 12
    PH.trace(p, label)
    return p
end
local function pair(className, units)
    row += 1
    local name = className .. "-" .. tostring(units)
    local gap = units / 1000000
    local a = part(name .. "-left", -gap / 2, row * 2)
    local b = part(name .. "-right", gap / 2, row * 2)
    local first, second = Instance.new("Attachment", a), Instance.new("Attachment", b)
    if className == "UniversalConstraint" then second.CFrame = CFrame.Angles(0, 0, math.pi / 2) end
    local joint = Instance.new(className)
    joint.Attachment0, joint.Attachment1, joint.Parent = first, second, scene
end
part("free", 0, 0)
for _, units in {125000, 149000, 150000, 151000, 156250, 160000, 166500, 166667, 166800, 170000, 175000, 180000, 187500, 190000, 195000, 200000, 205000} do
    pair("HingeConstraint", units)
    pair("HingeConstraint", -units)
end
for _, className in {"BallSocketConstraint", "UniversalConstraint"} do
    for _, units in {150000, 166667, 175000, 190000, 200000} do
        pair(className, units)
        pair(className, -units)
    end
end
PH.run(8)
