-- physics: frames=10 context=server tags=measurement,rod,inertia,position studio-version=0.747
-- Two free cubes share a length correction with centred, offset or opposed attachment arms.
local group = Instance.new("Folder", workspace)
local gravity = workspace.Gravity
workspace.Gravity = 0
local lane = 0
local function arm(name, mass, offsetA, offsetB, reverse)
    lane += 1
    local function part(x, offset, density, suffix)
        local p = PH.part({
            Name = name .. suffix, Size = Vector3.one, Position = Vector3.new(x, -offset, lane * 5),
            CanTouch = false, CanCollide = false, CustomPhysicalProperties = PhysicalProperties.new(density, 0, 0),
        }, group)
        p:SetNetworkOwner(nil)
        local attachment = Instance.new("Attachment", p)
        attachment.Position = Vector3.yAxis * offset
        PH.trace(p, name .. suffix)
        return p, attachment
    end
    local a, u = part(0, offsetA, mass, ".a")
    local b, v = part(3, offsetB, 1, ".b")
    local rod = Instance.new("RodConstraint")
    rod.Attachment0 = if reverse then v else u
    rod.Attachment1 = if reverse then u else v
    rod.Length, rod.Parent = 5, a
    PH.at(7, function() b.AssemblyLinearVelocity += Vector3.xAxis * 8 end)
end
for _, mass in { 0.5, 1, 3, 8 } do
    for i, arms in { { 0, 0 }, { 0.25, 0 }, { 0, 0.25 }, { 0.25, 0.25 }, { -0.5, 0.25 } } do
        local name = string.format("m%g.a%d", mass, i)
        arm(name, mass, arms[1], arms[2], false)
        arm(name .. "Reverse", mass, arms[1], arms[2], true)
    end
end
PH.run(10)
group:Destroy()
workspace.Gravity = gravity
