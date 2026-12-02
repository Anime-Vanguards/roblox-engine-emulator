-- physics: frames=20 context=server tags=measurement,rod,position studio-version=0.747
-- Compare the axial pose correction at birth and after a Length write. Free pairs fall together.
local group = Instance.new("Folder", workspace)
local gravity = workspace.Gravity
workspace.Gravity = 24

local function cube(name, position, density, anchored)
    local part = PH.part({
        Name = name, Position = position, Size = Vector3.one, Anchored = anchored,
        CanCollide = false, CanTouch = false, CustomPhysicalProperties = PhysicalProperties.new(density, 0, 0),
    }, group)
    if not anchored then part:SetNetworkOwner(nil) end
    return part
end

for index, setup in {
    { "coincident", 0, 5, 0 }, { "compression", 2, 5, 2 }, { "stretch", 8, 5, 8 },
    { "plusQuarter", 4.75, 5, 5.25 }, { "minusQuarter", 5.25, 5, 4.75 },
    { "near", 4.99, 5, 4.99 }, { "nearZero", 0.25, 0, 0.25 },
    { "heavy", 2, 5, 2, 3 }, { "anchored", 2, 5, 2, 1, true },
} do
    local label, initial, target, changed, density, anchored = table.unpack(setup)
    local origin = Vector3.new(0, 80, 16 * index)
    local a = cube(label .. ".a", origin, density or 1, anchored == true)
    local b = cube(label .. ".b", origin + initial * Vector3.xAxis, 1, false)
    if not anchored then a.AssemblyLinearVelocity = Vector3.zAxis * 12 end
    b.AssemblyLinearVelocity = Vector3.zAxis * 12
    local rod = Instance.new("RodConstraint")
    rod.Attachment0 = Instance.new("Attachment", a)
    rod.Attachment1 = Instance.new("Attachment", b)
    rod.Length, rod.Parent = target, a
    PH.trace(a, label .. ".a")
    PH.trace(b, label .. ".b")
    PH.at(10, function() rod.Length = changed end)
end

local clock = cube("free", Vector3.new(0, 96, -64), 1, false)
clock.AssemblyLinearVelocity = Vector3.zAxis * 12
PH.trace(clock, "free")
PH.run(20)
group:Destroy()
workspace.Gravity = gravity
