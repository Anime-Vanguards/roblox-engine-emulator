-- physics: frames=6 context=server tags=movers,rocket,contact,velocity studio-version=0.747
-- Compare a force applied at a shared face with pre-existing closing velocity and penetration.
local gravity = workspace.Gravity
workspace.Gravity = 0
local group = Instance.new("Folder", workspace)
local lane = 0

local function cube(label, position)
    local p = PH.part({ Name = label, Size = Vector3.one, Position = position }, group)
    p:SetNetworkOwner(nil)
    PH.trace(p, label)
    return p
end

local function arm(label, gap, speed, anchored, collide, drive, late)
    lane += 1
    local start = Vector3.new(0, 0, lane * 12)
    local face = start + Vector3.xAxis * (1 + gap)
    local body = cube(label .. ".body", start)
    local target = cube(label .. ".target", if late then face + 12 * Vector3.xAxis else face)
    body.CanCollide, target.CanCollide = collide, collide
    target.Anchored = anchored
    local function activate()
        if late then target.CFrame = CFrame.new(face) end
        body.AssemblyLinearVelocity = Vector3.xAxis * speed
        if drive == "off" then return end
        local rocket = Instance.new("RocketPropulsion")
        if drive == "axial" then rocket.TurnP = 0 end
        rocket.Target = target
        rocket.Parent = body
        rocket:Fire()
    end
    if late then PH.at(4, activate) else activate() end
end

local clock = cube("clock", Vector3.new(0, 24, 0))
clock.CanCollide = false
clock.AssemblyLinearVelocity = Vector3.xAxis * 12
local epsilon = 1 / 4096
for _, support in { "mobile", "fixed" } do
    local anchored = support == "fixed"
    for _, motion in { {"rest", 0}, {"closing", 4} } do
        local name, speed = support .. "." .. motion[1], motion[2]
        arm(name .. ".free", 0, speed, anchored, false, "rocket")
        arm(name .. ".touch", 0, speed, anchored, true, "rocket")
        arm(name .. ".gap", epsilon, speed, anchored, true, "rocket")
        arm(name .. ".overlap", -epsilon, speed, anchored, true, "rocket")
        arm(name .. ".passive", 0, speed, anchored, true, "off")
    end
end

arm("mobile.separating.touch", 0, -4, false, true, "rocket")
arm("mobile.separating.free", 0, -4, false, false, "rocket")
arm("mobile.rest.floatAbove", 2^-23, 0, false, true, "rocket")
arm("mobile.rest.floatBelow", -2^-24, 0, false, true, "rocket")
arm("mobile.rest.axial", 0, 0, false, true, "axial")
arm("mobile.closing.axial", 0, 4, false, true, "axial")
arm("mobile.rest.axialFree", 0, 0, false, false, "axial")
arm("mobile.closing.axialFree", 0, 4, false, false, "axial")
for _, motion in { {"rest", 0}, {"closing", 4} } do
    local name, speed = "late." .. motion[1], motion[2]
    arm(name .. ".free", 0, speed, false, false, "rocket", true)
    arm(name .. ".touch", 0, speed, false, true, "rocket", true)
    arm(name .. ".gap", epsilon, speed, false, true, "rocket", true)
    arm(name .. ".overlap", -epsilon, speed, false, true, "rocket", true)
end
PH.run()
group:Destroy()
workspace.Gravity = gravity
