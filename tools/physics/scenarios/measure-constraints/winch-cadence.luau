-- physics: frames=128 context=server tags=measurement,rope,winch,stepping studio-version=0.747
-- Track slack cables with reversed endpoints and different start times while a distant cube changes speed.
local group = Instance.new("Folder", workspace)
local oldGravity = workspace.Gravity
workspace.Gravity = 0

local function cube(name, position, anchored)
    local part = PH.part({
        Name = name, Position = position, Size = Vector3.one * 2, Anchored = anchored,
        CanCollide = false, CanTouch = false, CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
    }, group)
    if not anchored then part:SetNetworkOwner(nil) end
    return part
end

for i, name in { "anchor0", "anchor1", "free", "freeLate" } do
    local origin = Vector3.new(0, 80, 20 * i)
    local base = cube(name .. "Base", origin, name == "anchor0" or name == "anchor1")
    local bob = cube(name .. "Bob", origin + 5 * Vector3.xAxis, false)
    local rope = Instance.new("RopeConstraint")
    local a, b = Instance.new("Attachment", base), Instance.new("Attachment", bob)
    rope.Attachment0, rope.Attachment1 = if name == "anchor1" then b else a, if name == "anchor1" then a else b
    rope.Length, rope.WinchTarget, rope.WinchSpeed = 32, 3, 2
    rope.WinchForce, rope.WinchResponsiveness, rope.WinchEnabled = 10000, 45, name ~= "freeLate"
    rope.Parent = base
    if name == "freeLate" then PH.at(49, function() rope.WinchEnabled = true end) end
    PH.trace(bob, name)
    local function read()
        PH.note(name .. ".bound", string.format("%.9g %.9g", rope.Length, rope.CurrentDistance))
    end
    read()
    for frame = 2, 128 do PH.at(frame, read) end
end

local slow = cube("Clock", Vector3.new(0, 160, -200), false)
slow.AssemblyLinearVelocity = 12 * Vector3.xAxis
PH.trace(slow, "clock")

local driver = cube("Driver", Vector3.new(0, 200, -400), false)
local force = Instance.new("VectorForce")
force.Attachment0 = Instance.new("Attachment", driver)
force.RelativeTo = Enum.ActuatorRelativeTo.World
force.ApplyAtCenterOfMass = true
-- Vertical acceleration lets the change in position reveal the driver's physical step size.
force.Force = Vector3.yAxis * (24 * driver.AssemblyMass)
force.Parent = driver
local function setSpeed(x)
    driver.AssemblyLinearVelocity += Vector3.xAxis * (x - driver.AssemblyLinearVelocity.X)
end
setSpeed(12)
PH.at(33, function() setSpeed(360) end)
PH.at(65, function() setSpeed(12) end)
PH.at(97, function() setSpeed(360) end)
PH.trace(driver, "driver")
PH.run(128)
group:Destroy()
workspace.Gravity = oldGravity
