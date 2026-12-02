-- physics: frames=8 context=server tags=measurement,spring,limits,cadence studio-version=0.747
-- Crossed lower stops begin with the same gap and independently vary endpoint mobility and motion.
local group = Instance.new("Folder", workspace)
local gravity = workspace.Gravity
workspace.Gravity = 0
local lane = 0
for _, fixed in { true, false } do
    for _, speed in { 0, 0.125, 12 } do
        for _, spec in { { "unforced", 0, 0, 1000 }, { "forceOff", 64, 16, 0 }, { "damped", 0, 16, 1000 } } do
            lane += 1
            local label = (if fixed then "fixed" else "free") .. tostring(speed) .. spec[1]
            local function part(x, suffix, anchored)
                local p = PH.part({
                    Name = label .. suffix, Position = Vector3.new(x, 0, lane * 5), Size = Vector3.one,
                    Anchored = anchored, CanCollide = false, CanTouch = false,
                    CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
                }, group)
                if not anchored then
                    p:SetNetworkOwner(nil)
                    p.AssemblyLinearVelocity = Vector3.zAxis * speed
                end
                PH.trace(p, label .. suffix)
                return p
            end
            local a, b = part(0, ".a", fixed), part(1, ".b", false)
            local spring = Instance.new("SpringConstraint")
            spring.Attachment0 = Instance.new("Attachment", a)
            spring.Attachment1 = Instance.new("Attachment", b)
            spring.FreeLength, spring.Stiffness, spring.Damping, spring.MaxForce = 4, spec[2], spec[3], spec[4]
            spring.MinLength, spring.MaxLength, spring.LimitsEnabled, spring.Parent = 3, 5, true, a
        end
    end
end
PH.run(8)
group:Destroy()
workspace.Gravity = gravity
