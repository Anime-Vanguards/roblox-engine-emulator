-- physics: frames=11 context=server tags=measurement,hinge,cadence
-- After eight callbacks vary the common motion across and along the mature pivot edit.
game:GetService("Players").CharacterAutoLoads = false
workspace.Gravity = 24
local scene = Instance.new("Folder", workspace)
local lane = 0

local function body(name, velocity)
    local part = PH.part({
        Name = name, Position = Vector3.new(0, 4, lane * 0.125), Size = Vector3.one,
        CanCollide = false, CanTouch = false, CanQuery = true,
    }, scene)
    part:SetNetworkOwner(nil)
    part.AssemblyLinearVelocity = velocity
    PH.trace(part, name)
    return part
end

local function pair(label, velocity, gap)
    lane += 1
    local name = label .. "." .. gap
    local a = Instance.new("Attachment", body(name .. ".a", velocity))
    local b = Instance.new("Attachment", body(name .. ".b", velocity))
    local hinge = Instance.new("HingeConstraint")
    hinge.Attachment0, hinge.Attachment1, hinge.Parent = a, b, scene
    PH.at(9, function() b.Position = Vector3.xAxis * (gap / 1000) end)
end

local V = Vector3.new
body("free", V(0, 3.2, 1))
for _, arm in {
    {"slow", V(0, 3.2, 1)}, {"across6", V(0, 3.2, 6)}, {"across18", V(0, 3.2, 18)},
    {"along6", V(6, 3.2, 1)}, {"against6", V(-6, 3.2, 1)}, {"diagonal", V(-8, -3, 10)},
} do
    for _, gap in {0, 40, 60, 80, 100, 120, 140, 150, 160, 170, 180, 190, 200,
        210, 220, 230, 240, 260, 280, 300, 320, 340, 360, 380, 400, 420, 440,
        460, 480, 500, 520, 540, 560, 580, 600, 650, 700, 800} do
        pair(arm[1], arm[2], gap)
    end
end
PH.run(11)
