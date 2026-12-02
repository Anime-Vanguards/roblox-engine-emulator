-- physics: frames=12 context=server tags=measurement,hinge,ball-socket,universal,mass-ratio studio-version=0.747
-- Centred unequal-mass pivots share a position error or an axial launch in both attachment orders.
game:GetService("Players").CharacterAutoLoads = false
workspace.Gravity = 96
local scene = Instance.new("Folder", workspace)
local row = 0
local function part(label, x, z, density, vx)
    local p = PH.part({ Name = label, Position = Vector3.new(x, 48, z), Size = Vector3.one,
        CanCollide = false, CanTouch = false, CanQuery = true }, scene)
    p.CustomPhysicalProperties = PhysicalProperties.new(density, 0, 0, 1, 1)
    p:SetNetworkOwner(nil)
    p.AssemblyLinearVelocity = Vector3.new(vx, 0, 12)
    PH.trace(p, label)
    return p
end
local function pair(className, density, reverse, impact)
    row += 1
    local label = className .. "-" .. tostring(density) .. (if reverse then "-rev" else "-fwd") .. (if impact then "-impact" else "-gap")
    local a = part(label .. "-left", 0, row * 2, density, 0)
    local b = part(label .. "-right", if impact then 0 else 2, row * 2, 1, if impact then 8 else 0)
    local first = Instance.new("Attachment", if reverse then b else a)
    local second = Instance.new("Attachment", if reverse then a else b)
    if className == "UniversalConstraint" then second.CFrame = CFrame.Angles(0, 0, math.pi / 2) end
    local joint = Instance.new(className)
    joint.Attachment0, joint.Attachment1, joint.Parent = first, second, scene
end
part("free", 0, 0, 1, 0)
for _, className in {"HingeConstraint", "BallSocketConstraint", "UniversalConstraint"} do
    for _, density in {0.25, 1, 3, 8} do
        for _, reverse in {false, true} do
            pair(className, density, reverse, false)
            pair(className, density, reverse, true)
        end
    end
end
PH.run(12)
