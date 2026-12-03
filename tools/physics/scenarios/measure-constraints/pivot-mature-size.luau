-- physics: frames=12 context=server tags=measurement,hinge,cadence
-- Cross the mature hinge edit boundary while varying cube width and the mass ratio.
game:GetService("Players").CharacterAutoLoads = false
workspace.Gravity = 96
local scene = Instance.new("Folder", workspace)
local lane = 0

local function body(name, height, size, density)
    local part = PH.part({
        Name = name, Position = Vector3.new(0, height, 0), Size = Vector3.one * size,
        CanCollide = false, CanTouch = false, CanQuery = true,
        CustomPhysicalProperties = PhysicalProperties.new(density, 0, 0),
    }, scene)
    part:SetNetworkOwner(nil)
    part.AssemblyLinearVelocity = 12 * Vector3.zAxis
    PH.trace(part, name)
    return part
end

local function arm(shape, size, densityA, densityB, units)
    lane += 1
    local name = shape .. "." .. units
    local height = 32 + lane * 2
    local a = Instance.new("Attachment", body(name .. ".a", height, size, densityA))
    local b = Instance.new("Attachment", body(name .. ".b", height, size, densityB))
    local hinge = Instance.new("HingeConstraint")
    hinge.Attachment0, hinge.Attachment1, hinge.Parent = a, b, scene
    PH.at(9, function() b.Position = Vector3.xAxis * (units / 10000) end)
end

body("free", 32, 1, 1)
for _, shape in { {"unit", 1, 1, 1}, {"half", 0.5, 1, 1}, {"double", 2, 1, 1},
    {"heavy", 1, 3, 3}, {"heavyA", 1, 3, 1}, {"heavyB", 1, 1, 3} } do
    for _, units in { 0, 2500, 3000, 4000, 5000, 5500, 5550, 5600, 5624, 5625, 5626,
        5650, 5700, 5750, 5800, 5850, 5900, 5950, 5999, 6000, 6500, 7500, 10000, 12000 } do
        arm(shape[1], shape[2], shape[3], shape[4], units)
    end
end
PH.run(12)
