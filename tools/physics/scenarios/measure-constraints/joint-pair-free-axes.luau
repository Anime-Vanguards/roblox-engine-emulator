-- physics: frames=48 context=server tags=measurement,contact,hinge,ball-socket,universal,prismatic,cylindrical studio-version=0.747
-- A rail can slide apart and an off-centre pin can turn apart. A third part can still stop the slider.
game:GetService("Players").CharacterAutoLoads = false
workspace.Gravity = 0
local scene = Instance.new("Folder", workspace)

local function part(name, cf, size, fixed, solid)
    return PH.part({ Name = name, CFrame = cf, Size = size, Anchored = fixed, CanCollide = solid }, scene)
end
local function attach(body, frame)
    local a = Instance.new("Attachment")
    a.CFrame, a.Parent = body.CFrame:ToObjectSpace(frame), body
    return a
end

local function measure(className, solid, z, barrier)
    local rail = className == "PrismaticConstraint" or className == "CylindricalConstraint"
    local name = className .. (if barrier then "-barrier" elseif solid then "-solid" else "-pass")
    local frame = CFrame.new(0, 30, z)
    local shape = if rail then Vector3.one else Vector3.new(2.4, 0.6, 0.6)
    local base = part(name .. "-base", frame, shape, true, solid)
    local cf = if rail then frame * CFrame.new(0.6, 0, 0)
        else frame * CFrame.new(0.15, 0.38, 0) * CFrame.Angles(0, 0, 0.12)
    local body = part(name .. "-body", cf, shape, false, true)
    body:SetNetworkOwner(nil)
    local pivot = frame * CFrame.new(-0.9, 0.15, 0)
    local axis = if rail then frame elseif className == "UniversalConstraint" then pivot * CFrame.Angles(math.pi/2, 0, 0)
        else pivot * CFrame.Angles(0, -math.pi / 2, 0)
    local c = Instance.new(className)
    c.Attachment0 = attach(base, axis)
    c.Attachment1 = attach(body, axis)
    if className == "UniversalConstraint" then
        c.Attachment1.CFrame = c.Attachment1.CFrame * CFrame.Angles(math.pi/2, 0, 0)
    end
    c.Parent = body
    if barrier then part(name .. "-wall", frame * CFrame.new(3, 0, 0), Vector3.one, true, true) end
    PH.trace(body, name)
    PH.at(12, function()
        if rail then body.AssemblyLinearVelocity = Vector3.xAxis * 6
        else body.AssemblyAngularVelocity = Vector3.zAxis * -1 end
    end)
    PH.at(32, function() c.Enabled = false end)
end

for i, className in {"HingeConstraint", "BallSocketConstraint", "UniversalConstraint", "PrismaticConstraint", "CylindricalConstraint"} do
    measure(className, true, i * 18, false)
    measure(className, false, i * 18 + 6, false)
end
measure("PrismaticConstraint", true, 110, true)
PH.run(48)
