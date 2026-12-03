-- physics: frames=16 context=server tags=measurement,limits,hinge,slider,cylinder,socket,universal
-- Tighten an existing stop on a stationary centred joint. Both ends are traced so split
-- corrections, signs and any physical impulse can be read separately after the same edit.
game:GetService("Players").CharacterAutoLoads = false
workspace.Gravity = 0
local scene = Instance.new("Folder", workspace)
local lane = 0

local function part(name, anchored, pose)
    local p = PH.part({
        Name = name, CFrame = pose, Size = Vector3.one, Anchored = anchored,
        CanCollide = false, CanTouch = false, CanQuery = true,
    }, scene)
    if not anchored then p:SetNetworkOwner(nil) end
    PH.trace(p, name)
    return p
end

local function rig(kind, coordinate, excess, free)
    lane += 1
    local name = kind .. "." .. coordinate .. "." .. excess .. (if free then ".free" else ".fixed")
    local base = CFrame.new(0, 4, lane)
    local cone = coordinate == "cone"
    local a = Instance.new("Attachment", part(name .. ".a", not free, base))
    local b = Instance.new("Attachment", part(name .. ".b", false, base))
    if cone then
        b.CFrame = CFrame.Angles(0, 0, math.rad(excess))
        -- Rotating B about world Z leaves its secondary perpendicular to A's
        -- secondary when B's secondary starts on world Z.
        if kind == "Universal" then b.CFrame *= CFrame.Angles(math.pi / 2, 0, 0) end
    end
    local joint = Instance.new(kind .. "Constraint")
    joint.Attachment0, joint.Attachment1 = a, b
    local lower, upper
    if cone then
        upper = if kind == "Universal" then "MaxAngle" else "UpperAngle"
        joint[upper], joint.LimitsEnabled = 180, true
    elseif coordinate == "linear" then
        lower, upper = "LowerLimit", "UpperLimit"
        joint[lower], joint[upper], joint.LimitsEnabled = -8, 8, true
    elseif kind == "Cylindrical" then
        lower, upper = "LowerAngle", "UpperAngle"
        joint[lower], joint[upper], joint.AngularLimitsEnabled = -170, 170, true
    elseif kind == "BallSocket" then
        lower, upper = "TwistLowerAngle", "TwistUpperAngle"
        joint[lower], joint[upper], joint.UpperAngle = -170, 170, 180
        joint.LimitsEnabled, joint.TwistLimitsEnabled = true, true
    else
        lower, upper = "LowerAngle", "UpperAngle"
        joint[lower], joint[upper], joint.LimitsEnabled = -170, 170, true
    end
    joint.Parent = scene
    PH.at(9, function()
        if cone then joint[upper] = 0
        elseif excess > 0 then joint[upper] = -excess
        else joint[lower] = -excess end
    end)
end

for _, free in {false, true} do
    for _, kind in {"Prismatic", "Cylindrical"} do
        for _, gap in {-3, -1, -0.5, 0.1, 0.5, 1, 3} do rig(kind, "linear", gap, free) end
    end
    for _, kind in {"Hinge", "Cylindrical", "BallSocket"} do
        for _, angle in {-85, -30, -10, 2, 5, 10, 17, 30, 60, 85} do rig(kind, "angular", angle, free) end
    end
    for _, kind in {"BallSocket", "Universal"} do
        for _, angle in {-85, -30, 2, 10, 30, 60, 85} do rig(kind, "cone", angle, free) end
    end
end
PH.run(16)
