-- physics: frames=118 context=server tags=measurement,rope,winch,stepping studio-version=0.747
-- Leave two slack cables quiet before an independent force accelerates through the speed grades.
local group = Instance.new("Folder", workspace)
local gravity = workspace.Gravity
workspace.Gravity = 0

local function cube(name, position, anchored)
    local part = PH.part({
        Name = name, Position = position, Size = Vector3.one * 2, Anchored = anchored,
        CanCollide = false, CanTouch = false, CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
    }, group)
    if not anchored then part:SetNetworkOwner(nil) end
    return part
end

for i, setup in { { "quiet", true, 5.25 }, { "far", true, 32 }, { "free", false, 32 } } do
    local name, anchored, length = table.unpack(setup)
    local origin = Vector3.new(0, 0, 20 * i)
    local base = cube(name .. "Base", origin, anchored)
    local bob = cube(name .. "Bob", origin + 5 * Vector3.xAxis, false)
    local rope = Instance.new("RopeConstraint")
    rope.Attachment0 = Instance.new("Attachment", base)
    rope.Attachment1 = Instance.new("Attachment", bob)
    rope.Length, rope.WinchTarget, rope.WinchSpeed = length, 1, 2
    rope.WinchForce, rope.WinchResponsiveness, rope.Parent = 10000, 45, base
    PH.at(65, function() rope.WinchEnabled = true end)
    PH.trace(bob, name)
    local function read() PH.note(name .. ".bound", string.format("%.9g %.9g", rope.Length, rope.CurrentDistance)) end
    read()
    for frame = 2, 118 do PH.at(frame, read) end
end

local driver = cube("Driver", Vector3.new(0, 0, -256), false)
driver.AssemblyLinearVelocity = Vector3.xAxis * 12
local force = Instance.new("VectorForce")
force.Attachment0 = Instance.new("Attachment", driver)
force.RelativeTo, force.ApplyAtCenterOfMass = Enum.ActuatorRelativeTo.World, true
local function accelerate(x) force.Force = driver.AssemblyMass * Vector3.new(x, 24, 0) end
accelerate(0)
force.Parent = driver
PH.at(70, function() accelerate(8500) end)
PH.at(74, function() accelerate(0) end)
PH.at(98, function() accelerate(-8500) end)
PH.at(102, function() accelerate(0) end)
PH.trace(driver, "driver")
PH.run(118)
group:Destroy()
workspace.Gravity = gravity
