-- physics: frames=12 context=server tags=measurement,hinge,limits,cadence
-- Cross the first mature angular stop edit on grounded and free cubes of two sizes.
-- Equal free cubes can also co-rotate before the edit without moving the joint angle.
game:GetService("Players").CharacterAutoLoads = false
workspace.Gravity = 0
local scene = Instance.new("Folder", workspace)
local lane = 0
local function body(name, side, anchored, spin)
    local p = PH.part({
        Name = name, Position = Vector3.new(0, 4, lane), Size = Vector3.one * side,
        CanCollide = false, CanTouch = false, CanQuery = true, Anchored = anchored,
    }, scene)
    if not anchored then
        p:SetNetworkOwner(nil)
        p.AssemblyAngularVelocity = Vector3.xAxis * spin
    end
    PH.trace(p, name)
    return p
end
for _, arm in {
    {"fixed1", 1, true, 0}, {"free1", 1, false, 0},
    {"fixed2", 2, true, 0}, {"free2", 2, false, 0},
    {"spinPlus", 1, false, 3}, {"spinMinus", 1, false, -3},
} do
    for _, degrees in {2, 3, 4, 4.5, 5, 5.2, 5.3, 5.35, 5.5, 5.75, 6, 6.5,
        7, 7.5, 8, 8.5, 9, 9.5, 9.6, 9.7, 9.8, 10, 11, 12, 14} do
        lane += 1
        local name = arm[1] .. "." .. degrees
        local a = Instance.new("Attachment", body(name .. ".a", arm[2], arm[3], arm[4]))
        local b = Instance.new("Attachment", body(name .. ".b", arm[2], false, arm[4]))
        local hinge = Instance.new("HingeConstraint")
        hinge.Attachment0, hinge.Attachment1 = a, b
        hinge.LowerAngle, hinge.UpperAngle, hinge.LimitsEnabled = -170, 170, true
        hinge.Parent = scene
        PH.at(9, function() hinge.UpperAngle = -degrees end)
    end
end
PH.run(12)
