-- physics: frames=6 context=server tags=measurement,rod,cadence studio-version=0.747
-- A common fall distinguishes the two starts on both sides of the rod's target length.
local group = Instance.new("Folder", workspace)
local gravity = workspace.Gravity
workspace.Gravity = 24
local lane = 0
local function arm(error, side, size)
    lane += 1
    local name = string.format("e%.6f.s%d.d%d", error, side, size)
    local function part(x, suffix)
        local p = PH.part({
            Name = name .. suffix, Size = Vector3.one * size, Position = Vector3.new(x, 0, lane * 6),
            CanCollide = false, CanTouch = false, CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
        }, group)
        p:SetNetworkOwner(nil)
        p.AssemblyLinearVelocity = Vector3.zAxis * 12
        PH.trace(p, name .. suffix)
        return p
    end
    local a, b = part(0, ".a"), part(5 + side * error, ".b")
    local rod = Instance.new("RodConstraint")
    rod.Attachment0 = Instance.new("Attachment", a)
    rod.Attachment1 = Instance.new("Attachment", b)
    rod.Length, rod.Parent = 5, a
end
for _, sign in { -1, 1 } do
    for _, gap in { 0.145, 0.15, 0.155, 0.15625, 0.16, 0.1625, 1/6, 0.17, 0.175,
            0.18, 0.185, 0.1875, 0.19, 0.195, 0.2, 0.21, 1.2, 2.4 } do
        arm(gap, sign, 1)
    end
    for _, gap in { 0.075, 0.15, 0.2, 0.3, 0.375, 0.4 } do arm(gap, sign, 2) end
end
PH.run(6)
group:Destroy()
workspace.Gravity = gravity
