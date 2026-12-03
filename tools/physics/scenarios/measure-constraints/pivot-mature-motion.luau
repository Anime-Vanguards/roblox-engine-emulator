-- physics: frames=11 context=server tags=measurement,hinge,cadence
-- The hinge and gap edit are identical while the common starting velocity changes.
game:GetService("Players").CharacterAutoLoads = false
workspace.Gravity = 96
local scene = Instance.new("Folder", workspace)
local lane = 0

local function body(name, height, velocity)
    local part = PH.part({
        Name = name, Position = Vector3.new(0, height, 0), Size = Vector3.one,
        CanCollide = false, CanTouch = false, CanQuery = true,
    }, scene)
    part:SetNetworkOwner(nil)
    part.AssemblyLinearVelocity = velocity
    PH.trace(part, name)
    return part
end

local function arm(label, velocity, units)
    lane += 1
    local height = 32 + lane * 2
    local name = label .. "." .. units
    local a = Instance.new("Attachment", body(name .. ".a", height, velocity))
    local b = Instance.new("Attachment", body(name .. ".b", height, velocity))
    local hinge = Instance.new("HingeConstraint")
    hinge.Attachment0, hinge.Attachment1, hinge.Parent = a, b, scene
    PH.at(9, function() b.Position = Vector3.xAxis * (units / 10000) end)
end

local V = Vector3.new
for _, group in { {"drift12", V(0,0,12)}, {"drift1", V(0,0,1)}, {"drift24", V(0,0,24)},
    {"up10", V(0,10,12)}, {"down10", V(0,-10,12)}, {"along8", V(8,0,12)} } do
    for _, units in { 0, 1000, 1500, 2000, 2500, 3000, 3500, 4000, 4500, 4750, 5000,
        5250, 5500, 5650, 5750, 5800, 5900, 5950, 6000, 6250, 6500, 6750, 7000,
        7250, 7500, 7750, 8000, 8500, 9000, 10000, 11000, 12000 } do
        arm(group[1], group[2], units)
    end
end
PH.run(11)
