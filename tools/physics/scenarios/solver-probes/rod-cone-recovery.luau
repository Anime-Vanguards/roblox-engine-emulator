-- physics: frames=32 context=server tags=rod,constraints,solver-probe
-- The two centres fall together. Vertical travel measures the step width independently of the cone in XZ.
local group = Instance.new("Folder", workspace)
local previousGravity = workspace.Gravity
workspace.Gravity = 24
local lane = 0
for _, speed in {0, 100, 250} do
    for _, tilt in {16, 20, 45, 80} do
        for _, reverse in {false, true} do
            lane += 1
            local label = string.format("v%d.angle%d.%s", speed, tilt, if reverse then "a0" else "a1")
            local function endpoint(x, name)
                local p = PH.part({
                    Name = name, Position = Vector3.new(x, 96, lane * 4), Size = Vector3.one * 2,
                    CanCollide = false, CanTouch = false, CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
                }, group)
                p:SetNetworkOwner(nil)
                p.AssemblyLinearVelocity = Vector3.yAxis * -speed
                PH.trace(p, label .. "." .. name)
                return Instance.new("Attachment", p)
            end
            local left, right = endpoint(0, "left"), endpoint(4, "right")
            right.CFrame = CFrame.Angles(0, math.rad(180 + tilt), 0)
            local rod = Instance.new("RodConstraint")
            rod.Attachment0 = if reverse then right else left
            rod.Attachment1 = if reverse then left else right
            rod.Length, rod.LimitAngle0, rod.LimitAngle1 = 4, 180, 180
            rod.LimitsEnabled, rod.Parent = true, group
            PH.at(18, function()
                if reverse then rod.LimitAngle0 = 15 else rod.LimitAngle1 = 15 end
            end)
        end
    end
end
PH.run(32)
group:Destroy()
workspace.Gravity = previousGravity
