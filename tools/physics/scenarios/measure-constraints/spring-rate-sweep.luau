-- physics: frames=7 context=server tags=measurement,spring,cadence studio-version=0.747
-- Common vertical acceleration and forward translation identify the step of a spring at rest.
local group = Instance.new("Folder", workspace)
local gravity = workspace.Gravity
workspace.Gravity = 24
local lane = 0
local function arm(name, mass, stiffness, damping, side)
    lane += 1
    local function endPart(suffix, x)
        local p = PH.part({
            Name = name .. suffix, Size = Vector3.one * side, Position = Vector3.new(x, 0, lane * 6),
            CustomPhysicalProperties = PhysicalProperties.new(mass / side^3, 0, 0),
            CanTouch = false, CanCollide = false,
        }, group)
        p:SetNetworkOwner(nil)
        p.AssemblyLinearVelocity = Vector3.zAxis * 12
        PH.trace(p, name .. suffix)
        PH.note(name .. suffix .. ".mass", p.AssemblyMass)
        return Instance.new("Attachment", p)
    end
    local a, b = endPart(".a", 0), endPart(".b", 4)
    local spring = Instance.new("SpringConstraint")
    spring.FreeLength, spring.Stiffness, spring.Damping, spring.MaxForce = 4, stiffness, damping, 64
    spring.Attachment0, spring.Attachment1, spring.Parent = a, b, group
end
for _, k in {0, 64, 256, 512, 1024, 2000, 4096} do
    for _, d in {0, 24, 48, 72, 96, 144} do
        arm(string.format("k%d.d%d", k, d), 0.5, k, d, 1)
    end
end
for _, m in {0.25, 1, 2} do
    for _, kd in {{64, 96}, {1024, 72}, {2000, 96}, {4096, 0}} do
        local k, d = kd[1], kd[2]
        local label = string.format("m%g.k%d.d%d", m, k, d)
        arm(label, m, k, d, 1)
        arm(label .. "Scaled", m, k * m / 0.5, d * m / 0.5, 1)
    end
end
for _, side in {0.5, 2} do
    arm(string.format("side%g.soft", side), 0.5, 64, 96, side)
    arm(string.format("side%g.stiff", side), 0.5, 2000, 96, side)
end
PH.run(7)
group:Destroy()
workspace.Gravity = gravity
