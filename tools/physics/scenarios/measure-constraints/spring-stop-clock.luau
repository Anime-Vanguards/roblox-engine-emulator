-- physics: frames=10 context=server tags=measurement,spring,limits,cadence studio-version=0.747
-- Common free motion reveals the physical step lengths while the stop corrects the axial gap.
local group = Instance.new("Folder", workspace)
local gravity = workspace.Gravity
workspace.Gravity = 24
for index, spec in {
    { "lower", 1, 0, 0, 1000 }, { "upper", 7, 0, 0, 1000 },
    { "open", 4, 0, 0, 1000 }, { "forceOff", 1, 64, 16, 0 },
    { "elastic", 1, 64, 0, 1000 }, { "damper", 1, 0, 16, 1000 },
} do
    local name, gap, stiffness, damping, maxForce = table.unpack(spec)
    local function cube(suffix, x)
        local part = PH.part({
            Name = name .. suffix, Position = Vector3.new(x, 0, index * 6), Size = Vector3.one,
            CanCollide = false, CanTouch = false, CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
        }, group)
        part:SetNetworkOwner(nil)
        part.AssemblyLinearVelocity = Vector3.zAxis * 12
        PH.trace(part, name .. suffix)
        return part
    end
    local a, b = cube(".a", 0), cube(".b", gap)
    local spring = Instance.new("SpringConstraint")
    spring.Attachment0 = Instance.new("Attachment", a)
    spring.Attachment1 = Instance.new("Attachment", b)
    spring.FreeLength, spring.Stiffness, spring.Damping, spring.MaxForce = 4, stiffness, damping, maxForce
    spring.MinLength, spring.MaxLength, spring.LimitsEnabled, spring.Parent = 3, 5, true, a
end
PH.run(10)
group:Destroy()
workspace.Gravity = gravity
