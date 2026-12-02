-- physics: frames=16 context=server tags=measurement,plane,cadence studio-version=0.747
-- Pure normal offset at birth, then a second offset while the endpoints share gravity.
local group = Instance.new("Folder", workspace)
local previousGravity = workspace.Gravity
workspace.Gravity = 0
local lane = 0
local function arm(name, offset, fixed, reverse, commonSpeed)
    lane += 1
    local function part(x, suffix, anchored)
        local p = PH.part({
            Name = name .. suffix, Size = Vector3.one, Position = Vector3.new(x, 0, lane * 6),
            CanCollide = false, CanTouch = false, Anchored = anchored,
            CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
        }, group)
        if not anchored then
            p:SetNetworkOwner(nil)
            p.AssemblyLinearVelocity = Vector3.zAxis * commonSpeed
        end
        PH.trace(p, p.Name)
        return p
    end
    local a, b = part(0, ".a", false), part(offset, ".b", fixed)
    local u, v = Instance.new("Attachment", a), Instance.new("Attachment", b)
    local plane = Instance.new("PlaneConstraint")
    plane.Attachment0 = if reverse then v else u
    plane.Attachment1 = if reverse then u else v
    plane.Parent = group
    PH.at(9, function() v.Position = Vector3.xAxis * -offset end)
end
for _, gap in {-2, -1, 0, 0.125, 1, 2, 4} do
    local suffix = string.format("%g", gap)
    arm("bodyNormal" .. suffix, gap, true, false, 0)
    arm("fixedNormal" .. suffix, gap, true, true, 0)
    arm("free" .. suffix, gap, false, false, 12)
end
arm("movingFixedNormal", 1, true, true, 12)
PH.at(5, function() workspace.Gravity = 24 end)
PH.run(16)
group:Destroy()
workspace.Gravity = previousGravity
