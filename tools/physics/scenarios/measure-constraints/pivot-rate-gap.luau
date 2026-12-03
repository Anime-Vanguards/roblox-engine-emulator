-- physics: frames=14 context=server tags=measurement,hinge,ball-socket,universal,cadence
-- Common drift and gravity measure each pair's own physical steps during an initial gap and a later attachment edit.
game:GetService("Players").CharacterAutoLoads = false
workspace.Gravity = 96
local scene = Instance.new("Folder", workspace)
local lane = 0

local function body(name, x, height)
    local part = PH.part({
        Name = name, Position = Vector3.new(x, height, 0), Size = Vector3.one,
        CanCollide = false, CanTouch = false, CanQuery = true,
    }, scene)
    part:SetNetworkOwner(nil)
    part.AssemblyLinearVelocity = Vector3.zAxis * 12
    PH.trace(part, name)
    return part
end

local function rig(kind, units, edit)
    lane += 1
    local name = kind .. "." .. units .. (if edit then ".edit" else ".birth")
    local gap = units / 10000
    local initial = if edit then 0 else gap
    local left = body(name .. ".a", -initial / 2, 32 + lane * 2)
    local right = body(name .. ".b", initial / 2, 32 + lane * 2)
    local a, b = Instance.new("Attachment", left), Instance.new("Attachment", right)
    if kind == "Universal" then b.CFrame = CFrame.Angles(0, 0, math.pi / 2) end
    local joint = Instance.new(kind .. "Constraint")
    joint.Attachment0, joint.Attachment1, joint.Parent = a, b, scene
    if edit then
        PH.at(9, function() b.Position = Vector3.xAxis * gap end)
    end
end

body("free", 0, 32)
rig("Hinge", 0, false)
for _, units in { 1500, 1875, 1900, 2000, 2500, 3000, 4000, 5000, 6000, 6500,
    7000, 7400, 7500, 7600, 7750, 7850, 7875, 7900, 8000, 8250, 8500, 9000, 10000, 12000, 20000 } do
    rig("Hinge", units, false)
    rig("Hinge", -units, false)
end
for _, kind in { "BallSocket", "Universal" } do
    for _, units in { 0, 1875, 2500, 5000, 6000, 7500, 7875, 8000, 9000, 10000, 20000 } do
        rig(kind, units, false)
    end
end
for _, kind in { "Hinge", "BallSocket", "Universal" } do
    for _, units in { -20000, 0, 2500, 7500, 20000 } do rig(kind, units, true) end
end
PH.run(14)
