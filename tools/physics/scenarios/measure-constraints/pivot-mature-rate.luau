-- physics: frames=27 context=server tags=measurement,hinge,ball-socket,universal,cadence
-- A common translation and gravity identify the two ends' step widths after an attachment edit on an established joint.
game:GetService("Players").CharacterAutoLoads = false
workspace.Gravity = 96
local scene = Instance.new("Folder", workspace)
local lane = 0

local function body(name, height)
    local part = PH.part({
        Name = name, Position = Vector3.new(0, height, 0), Size = Vector3.one,
        CanCollide = false, CanTouch = false, CanQuery = true,
    }, scene)
    part:SetNetworkOwner(nil)
    part.AssemblyLinearVelocity = Vector3.zAxis * 12
    PH.trace(part, name)
    return part
end

local function arm(kind, units)
    lane += 1
    local name = kind .. "." .. units
    local height = 32 + 2 * lane
    local a = Instance.new("Attachment", body(name .. ".a", height))
    local b = Instance.new("Attachment", body(name .. ".b", height))
    if kind == "Universal" then b.CFrame = CFrame.Angles(0, 0, math.pi / 2) end
    local joint = Instance.new(kind .. "Constraint")
    joint.Attachment0, joint.Attachment1, joint.Parent = a, b, scene
    PH.at(9, function() b.Position = Vector3.xAxis * (units / 10000) end)
end

body("free", 32)
for _, kind in { "Hinge", "BallSocket", "Universal" } do
    arm(kind, 0)
    for _, units in { 1875, 2500, 3000, 3750, 4000, 4500, 5000, 5500, 6000, 6500,
        6875, 7000, 7200, 7350, 7400, 7450, 7475, 7490, 7500, 7510, 7550, 7600, 8000, 10000 } do
        arm(kind, units)
        arm(kind, -units)
    end
end
PH.run(27)
