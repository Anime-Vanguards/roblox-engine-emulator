-- physics: frames=6 context=server tags=measurement,spring,cadence studio-version=0.747
-- Resolve the stiffness and damping boundaries, then repeat at the same reduced-mass ratios.
local group = Instance.new("Folder", workspace)
local oldGravity = workspace.Gravity
workspace.Gravity = 24
local lane = 0
local function arm(aMass, bMass, k, d)
    lane += 1
    local name = "b" .. lane
    local function body(suffix, x, mass)
        local p = PH.part({
            Name = name .. suffix, Size = Vector3.one, Position = Vector3.new(x, 0, lane * 2),
            CanCollide = false, CanTouch = false, CustomPhysicalProperties = PhysicalProperties.new(mass, 0, 0),
        }, group)
        p:SetNetworkOwner(nil)
        p.AssemblyLinearVelocity = Vector3.zAxis * 12
        return p
    end
    local a, b = body("a", 0, aMass), body("b", 4, bMass)
    local spring = Instance.new("SpringConstraint")
    spring.FreeLength, spring.Stiffness, spring.Damping, spring.MaxForce = 4, k, d, 64
    spring.Attachment0, spring.Attachment1 = Instance.new("Attachment", a), Instance.new("Attachment", b)
    spring.Parent = group
    PH.trace(a, name)
    PH.note(name .. ".params", string.format("%.9g %.9g %.9g %.9g", a.AssemblyMass, b.AssemblyMass, spring.Stiffness, spring.Damping))
end

for j = 0, 64 do arm(0.5, 0.5, 640 + j/4, 96) end
for _, m in {{0.25, 1}, {1, 0.25}, {0.25, 4}, {1, 1}, {2, 2}} do
    local scale = 4 * m[1] * m[2] / (m[1]+m[2])
    for k = 640, 656, 2 do arm(m[1], m[2], k*scale, 96*scale) end
end
for _, k in {656, 768, 4096, 25000} do
    for j = 3, 32 do arm(0.5, 0.5, k, j/32) end
end
for _, m in {{0.25, 1}, {1, 0.25}, {0.25, 4}, {1, 1}, {2, 2}} do
    local scale = 4 * m[1] * m[2] / (m[1]+m[2])
    for j = 1, 8 do arm(m[1], m[2], 4096*scale, j/8*scale) end
end
PH.run(6)
group:Destroy()
workspace.Gravity = oldGravity
