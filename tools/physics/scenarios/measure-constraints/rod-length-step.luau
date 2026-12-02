-- physics: frames=40 context=server tags=measurement,rod,cadence,force studio-version=0.747
-- Common X motion times each free pair. Y and Z measure gravity and a separately authored force.
local savedGravity = workspace.Gravity
workspace.Gravity = 24
local group = Instance.new("Folder", workspace)
local x, z = Vector3.xAxis, Vector3.zAxis
local lane = 0

local function setGravity(value)
    workspace.Gravity = value
    PH.note("gravity", workspace.Gravity)
end

PH.at(10, function() setGravity(48) end)
PH.at(34, function() setGravity(0) end)

local function part(label, position)
    local p = PH.part({
        Name = label, Position = position, Size = Vector3.one,
        CanCollide = false, CanTouch = false, CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
    }, group)
    p:SetNetworkOwner(nil)
    p.AssemblyLinearVelocity = x * 12
    PH.trace(p, label)
    return p
end

local function arm(label, change, kind, before, after)
    lane += 1
    local function endpoint(suffix, startX)
        local p = part(label .. suffix, Vector3.new(startX, 0, lane * 4))
        local point = Instance.new("Attachment", p)
        if kind then
            local drive = Instance.new(kind)
            if drive:IsA("VectorForce") then
                drive.Attachment0 = point
                drive.ApplyAtCenterOfMass = true
                drive.RelativeTo = Enum.ActuatorRelativeTo.World
            end
            local mass = p.AssemblyMass
            drive.Force, drive.Parent = z * (mass * before), p
            if before ~= after then
                PH.at(10, function() drive.Force = z * (mass * after) end)
                PH.at(34, function() drive.Force = z * (mass * before) end)
            end
        end
        return point
    end
    local a, b = endpoint(".a", -2.5), endpoint(".b", 2.5)
    local rod = Instance.new("RodConstraint")
    rod.Length, rod.Attachment0, rod.Attachment1, rod.Parent = 5, a, b, group
    if change ~= nil then
        local function setLength(value)
            rod.Length = value
            PH.note(label .. ".length", rod.Length)
        end
        PH.at(10, function() setLength(5 + change) end)
        PH.at(34, function() setLength(5) end)
    end
end

part("clock", Vector3.zero)
arm("unchanged", nil)
arm("same", 0)
for _, delta in {0.25, 0.5, 0.75, 0.875, 1, 1.125, 1.2, 1.25, 1.5, 2, 3} do
    arm("long" .. tostring(delta), delta)
    arm("short" .. tostring(delta), -delta)
end
for _, kind in {"VectorForce", "BodyForce"} do
    for _, setup in {{"constant", 24, 24}, {"start", 0, 24}, {"stop", 24, 0}, {"reverse", 24, -24}} do
        arm(kind .. "." .. setup[1], -3, kind, setup[2], setup[3])
        arm(kind .. "." .. setup[1] .. ".steadyLength", nil, kind, setup[2], setup[3])
    end
end
PH.run(40)
group:Destroy()
workspace.Gravity = savedGravity
