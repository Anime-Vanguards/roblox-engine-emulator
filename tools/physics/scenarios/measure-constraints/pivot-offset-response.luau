-- physics: frames=10 context=server tags=measurement,hinge,ball-socket,universal,mass-ratio,attachments studio-version=0.747
-- The gap starts along X, with signed Y offsets at the two free attachments. The hinge allows Z rotation.
game:GetService("Players").CharacterAutoLoads = false
workspace.Gravity = 0
local scene = Instance.new("Folder", workspace)
local row = 0
local function part(name, x, y, z, density, tall)
    local p = PH.part({ Name = name, Position = Vector3.new(x, y, z), Size = if tall then Vector3.new(1,2,1) else Vector3.one,
        CanCollide = false, CanTouch = false, CanQuery = true }, scene)
    p.CustomPhysicalProperties = PhysicalProperties.new(density, 0, 0, 1, 1)
    p:SetNetworkOwner(nil)
    PH.trace(p, name)
    return p
end
local function arm(className, density, offsets, reverse, tall)
    row += 1
    local name = className .. "-" .. tostring(density) .. "-" .. tostring(offsets.X * 100) .. "_" .. tostring(offsets.Y * 100)
        .. (if reverse then "-rev" else "-fwd") .. (if tall then "-tall" else "-cube")
    local a = part(name .. "-left", 0, -offsets.X, row * 4, density, tall)
    local b = part(name .. "-right", 2, -offsets.Y, row * 4, 1, false)
    local first, second = Instance.new("Attachment", a), Instance.new("Attachment", b)
    first.Position, second.Position = Vector3.yAxis * offsets.X, Vector3.yAxis * offsets.Y
    first.Axis, first.SecondaryAxis = Vector3.zAxis, Vector3.xAxis
    if className == "UniversalConstraint" then
        second.Axis, second.SecondaryAxis = Vector3.yAxis, Vector3.xAxis
    else
        second.Axis, second.SecondaryAxis = Vector3.zAxis, Vector3.xAxis
    end
    local joint = Instance.new(className)
    joint.Attachment0 = if reverse then second else first
    joint.Attachment1 = if reverse then first else second
    joint.Parent = scene
end
for _, className in {"HingeConstraint", "BallSocketConstraint", "UniversalConstraint"} do
    for _, density in {0.25, 3} do
        for _, offsets in {Vector2.new(0,0), Vector2.new(0.25,0), Vector2.new(-0.5,0.25)} do
            for _, reverse in {false,true} do arm(className, density, offsets, reverse, false) end
        end
        arm(className, density, Vector2.new(-0.5,0.25), false, true)
    end
end
PH.run(10)
