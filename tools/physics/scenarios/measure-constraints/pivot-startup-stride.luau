-- physics: frames=16 context=server tags=measurement,hinge,ball-socket,universal,cadence studio-version=0.747
-- Two equal free bodies share a transverse launch and gravity while their centred pivot recovers a known initial error.
game:GetService("Players").CharacterAutoLoads = false
workspace.Gravity = 96
local scene = Instance.new("Folder", workspace)
local velocity = Vector3.zAxis * 12
local function part(name, x, z)
    local p = PH.part({ Name = name, Position = Vector3.new(x, 64, z), Size = Vector3.one,
        CanCollide = false, CanTouch = false, CanQuery = true }, scene)
    p:SetNetworkOwner(nil)
    p.AssemblyLinearVelocity = velocity
    PH.trace(p, name)
    return p
end
local row = 0
local function pair(className, gap, parallel)
    row += 1
    local label = className .. "-" .. (if parallel then "parallel-" else "") .. tostring(math.round(gap * 100))
    local a = part(label .. "-left", -gap / 2, row * 4)
    local b = part(label .. "-right", gap / 2, row * 4)
    local first, second = Instance.new("Attachment", a), Instance.new("Attachment", b)
    if className == "UniversalConstraint" and not parallel then second.CFrame = CFrame.Angles(0, 0, math.pi / 2) end
    local joint = Instance.new(className)
    joint.Attachment0, joint.Attachment1, joint.Parent = first, second, scene
end
part("free", 0, 0)
for _, className in {"HingeConstraint", "BallSocketConstraint", "UniversalConstraint"} do
    for _, gap in {0, 0.01, 0.05, 0.1, 0.25, 1, 2} do pair(className, gap, false) end
end
pair("UniversalConstraint", 0, true)
pair("UniversalConstraint", 0.01, true)
PH.run(16)
