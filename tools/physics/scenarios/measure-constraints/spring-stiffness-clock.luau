-- physics: frames=10 context=server tags=measurement,spring,cadence studio-version=0.747
-- Equal mobile spheres keep a common vertical trajectory while the spring works along X.
local group = Instance.new("Folder", workspace)
local gravity = workspace.Gravity
workspace.Gravity = 24
for index, spec in {
    { "ordinary", 2, 64, 16, 10000, 4 },
    { "largeCapped", 1, 2000, 96, 64, 4 }, { "smallCapped", 0.2, 2000, 96, 64, 4 },
    { "smallWeakCap", 0.2, 2000, 96, 1, 4 }, { "smallLowStiffness", 0.2, 64, 96, 64, 4 },
    { "smallElastic", 0.2, 2000, 0, 64, 4 }, { "largeElastic", 1, 2000, 0, 64, 4 },
    { "largeDamped", 1, 64, 96, 64, 4 }, { "largeWeak", 1, 64, 0, 64, 4 },
    { "largeAtRest", 1, 2000, 96, 64, 0.25 }, { "smallAtRest", 0.2, 2000, 96, 64, 0.25 },
} do
    local name, diameter, stiffness, damping, limit, separation = table.unpack(spec)
    local function sphere(suffix, x)
        local part = PH.part({
            Name = name .. suffix, Position = Vector3.new(x, 0, 8 * index), Size = Vector3.one * diameter,
            Shape = Enum.PartType.Ball, Material = Enum.Material.Ice, CanCollide = false, CanTouch = false,
        }, group)
        part:SetNetworkOwner(nil)
        part.AssemblyLinearVelocity = Vector3.zAxis * 12
        PH.trace(part, name .. suffix)
        PH.note(name .. suffix .. ".mass", part.AssemblyMass)
        return part
    end
    local a, b = sphere(".a", 0), sphere(".b", separation)
    local spring = Instance.new("SpringConstraint")
    spring.Attachment0 = Instance.new("Attachment", a)
    spring.Attachment1 = Instance.new("Attachment", b)
    spring.FreeLength, spring.Stiffness, spring.Damping, spring.MaxForce = 0.25, stiffness, damping, limit
    spring.Parent = a
end
PH.run(10)
group:Destroy()
workspace.Gravity = gravity
