-- physics: frames=32 context=server tags=spring,constraints,solver-probe
-- The two ends fall together. Their vertical travel gives the step widths
-- independently of the radial spring and stop along X.
local group = Instance.new("Folder", workspace)
local previousGravity = workspace.Gravity
workspace.Gravity = 24
local lane = 0
for _, gap in {2.75, 4.5, 5.25} do
    for _, damping in {0, 16, 256} do
        for _, speed in {-2, 0, 2} do
            lane += 1
            local label = string.format("gap%.2f.d%d.v%d", gap, damping, speed)
            local function endpoint(x, vx, name)
                local p = PH.part({
                    Name = name, Position = Vector3.new(x, 100, lane * 4), Size = Vector3.one * 2,
                    CanCollide = false, CanTouch = false, CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
                }, group)
                p:SetNetworkOwner(nil)
                p.AssemblyLinearVelocity = Vector3.new(vx, -12, 0)
                PH.trace(p, label .. "." .. name)
                return Instance.new("Attachment", p)
            end
            local first = endpoint(0, -speed / 2, "Left")
            local second = endpoint(gap, speed / 2, "Right")
            local spring = Instance.new("SpringConstraint")
            spring.FreeLength, spring.Stiffness, spring.Damping = 4, 64, damping
            spring.MinLength, spring.MaxLength, spring.LimitsEnabled = 3, 5, true
            spring.Attachment0, spring.Attachment1, spring.Parent = first, second, group
        end
    end
end
PH.run(32)
group:Destroy()
workspace.Gravity = previousGravity
