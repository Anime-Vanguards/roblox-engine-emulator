-- physics: frames=7 context=server tags=measurement,spring,cadence studio-version=0.747
-- Both ends fall freely. Their vertical travel gives the step widths while the spring stays at rest.
local group = Instance.new("Folder", workspace)
local oldGravity = workspace.Gravity
workspace.Gravity = 24
local lane = 0

local function arm(name, massA, massB, stiffness, damping)
    lane += 1
    local function endpoint(suffix, x, mass)
        local p = PH.part({
            Name = name .. suffix, Size = Vector3.one, Position = Vector3.new(x, 0, lane * 3),
            CanCollide = false, CanTouch = false, CustomPhysicalProperties = PhysicalProperties.new(mass, 0, 0),
        }, group)
        p:SetNetworkOwner(nil)
        p.AssemblyLinearVelocity = Vector3.zAxis * 12
        return p
    end
    local a, b = endpoint("A", 0, massA), endpoint("B", 4, massB)
    local spring = Instance.new("SpringConstraint")
    spring.FreeLength, spring.Stiffness, spring.Damping, spring.MaxForce = 4, stiffness, damping, 64
    spring.Attachment0 = Instance.new("Attachment", a)
    spring.Attachment1 = Instance.new("Attachment", b)
    spring.Parent = group
    PH.trace(a, name)
    PH.note(name .. ".params", string.format("%.9g %.9g %.9g %.9g", a.AssemblyMass, b.AssemblyMass, spring.Stiffness, spring.Damping))
end

for k = 512, 1024, 16 do
    arm("equal" .. k, 0.5, 0.5, k, 96)
end
for _, k in {512, 768, 1024, 4096} do
    for i, d in {0, 0.0001, 0.01, 0.1, 1, 2, 4, 8, 12, 16, 24, 96} do
        arm(string.format("d%dg%d", k, i), 0.5, 0.5, k, d)
    end
end
for i, m in {{0.25, 1}, {1, 0.25}, {0.5, 2}, {2, 0.5}, {0.25, 4}, {1, 1}, {2, 2}} do
    for _, k in {256, 384, 512, 640, 768, 896, 1024, 1280, 1536, 1792, 2048, 3072, 4096} do
        arm(string.format("pair%dg%d", i, k), m[1], m[2], k, 96)
    end
end
PH.run(7)
group:Destroy()
workspace.Gravity = oldGravity
