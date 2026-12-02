-- physics: frames=186 context=server tags=measurement,rope,winch,cadence studio-version=0.747
-- Cross a distant driver's rate changes with the two slack cable ends' own motion.
local group = Instance.new("Folder", workspace)
local oldGravity = workspace.Gravity
workspace.Gravity = 0
local function cube(name, position, side, anchored)
    local part = PH.part({
        Name = name, Position = position, Size = Vector3.one * side, Anchored = anchored,
        CanCollide = false, CanTouch = false, CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
    }, group)
    if not anchored then part:SetNetworkOwner(nil) end
    return part
end
local function load(part, acceleration)
    local force = Instance.new("VectorForce")
    force.ApplyAtCenterOfMass, force.RelativeTo = true, Enum.ActuatorRelativeTo.World
    force.Attachment0 = Instance.new("Attachment", part)
    force.Force, force.Parent = part.AssemblyMass * acceleration, part
    return force
end
local lane = 0
local function cable(name, anchor, reverse, moving, start, speed, edited, small)
    lane += 1
    local origin = Vector3.xAxis * (lane * 8)
    local a, b = cube(name .. "A", origin, if small then 1 else 2, anchor), cube(name .. "B", origin + Vector3.xAxis * 5, 2, false)
    local rope = Instance.new("RopeConstraint")
    local u, v = Instance.new("Attachment", a), Instance.new("Attachment", b)
    rope.Attachment0, rope.Attachment1 = if reverse then v else u, if reverse then u else v
    rope.Length, rope.WinchTarget, rope.WinchSpeed = 128, 1, speed
    rope.WinchForce, rope.WinchResponsiveness = 10000, 45
    rope.WinchEnabled, rope.Parent = start == 0, a
    if start > 0 then PH.at(start, function() rope.WinchEnabled = true end) end
    for _, endpoint in {a, b} do
        if not endpoint.Anchored then
            if moving then
                endpoint.AssemblyLinearVelocity = Vector3.zAxis * 12
                load(endpoint, Vector3.yAxis * 6)
                if edited then
                    for _, change in {{119, 90}, {142, 240}, {163, 12}} do
                        PH.at(change[1], function()
                            local velocity = endpoint.AssemblyLinearVelocity
                            endpoint.AssemblyLinearVelocity = Vector3.new(velocity.X, velocity.Y, change[2])
                        end)
                    end
                end
            end
            PH.trace(endpoint, name .. (if endpoint == a then "A" else "B"))
        end
    end
    local function read() PH.note(name .. ".bound", string.format("%.9g %.9g", rope.Length, rope.CurrentDistance)) end
    read()
    for f = 2, 186 do PH.at(f, read) end
end
cable("world", true, false, false, 0, 3.75, false, false)
cable("fixedLate", true, false, false, 65, 3.75, false, false)
cable("rev", true, true, false, 65, 3.75, false, false)
cable("still", false, false, false, 65, 3.75, false, false)
cable("stillTwo", false, false, false, 65, 2, false, false)
cable("live", false, false, true, 0, 3.75, false, false)
cable("late", false, false, true, 65, 3.75, false, false)
cable("later", false, false, true, 81, 3.75, false, false)
cable("speed", false, false, true, 65, 3.75, true, false)
cable("small", false, false, true, 65, 3.75, true, true)
cable("smallRev", false, true, true, 65, 3.75, true, true)

local driver = cube("driver", Vector3.new(-128, 0, 0), 2, false)
driver.AssemblyLinearVelocity = Vector3.xAxis * 12
local drive = load(driver, Vector3.yAxis * 24)
local function accelerate(x) drive.Force = driver.AssemblyMass * Vector3.new(x, 24, 0) end
PH.at(70, function() accelerate(8500) end)
PH.at(74, function() accelerate(0) end)
PH.at(98, function() accelerate(-8500) end)
PH.at(102, function() accelerate(0) end)
PH.trace(driver, "driver")
PH.run(186)
group:Destroy()
workspace.Gravity = oldGravity
