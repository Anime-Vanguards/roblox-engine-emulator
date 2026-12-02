-- physics: frames=32 context=client tags=measurement,hinge,chain,cadence,mass-ratio studio-version=0.747
-- The observer is connected only along Z and can fall and travel along X freely.
local scene = Instance.new("Folder", workspace)
local travel = Vector3.xAxis * 12

local function part(x, z, size, density, anchored)
    local body = PH.part({Position = Vector3.new(x, 100, z), Size = size, Anchored = anchored, CanCollide = false}, scene)
    body.CustomPhysicalProperties = PhysicalProperties.new(density, 0, 0, 1, 1)
    return body
end

local function attachment(body, x)
    local endpoint = Instance.new("Attachment")
    endpoint.Position = Vector3.xAxis * x
    endpoint.Axis, endpoint.SecondaryAxis = Vector3.zAxis, Vector3.yAxis
    endpoint.Parent = body
    return endpoint
end

local function chain(label, densities, fixed, z, observed)
    local size = Vector3.new(1, 0.35, 0.35)
    local previous = part(0, z, Vector3.one, 1, fixed)
    if not fixed then previous.AssemblyLinearVelocity = travel end
    for link, density in densities do
        local current = part(link, z, size, density, false)
        if not fixed then current.AssemblyLinearVelocity = travel end
        local hinge = Instance.new("HingeConstraint")
        hinge.Attachment0 = attachment(previous, 0.5)
        hinge.Attachment1 = attachment(current, -0.5)
        hinge.Parent = current
        previous = current
    end
    PH.trace(previous, label .. (if observed then "-watched" else "-bare"))
    if observed then
        local sensor = part(-2, z, Vector3.one, 1, false)
        sensor.AssemblyLinearVelocity = travel
        local plane = Instance.new("PlaneConstraint")
        plane.Attachment0, plane.Attachment1 = attachment(previous, 0), attachment(sensor, 0)
        plane.Parent = sensor
        PH.trace(sensor, label .. "-clock")
    end
end

for i, setup in {
    {"two-equal", {1, 1}, true},
    {"two-heavy-tip", {1, 8}, true},
    {"two-light-tip", {1, 0.125}, true},
    {"two-uniform-heavy", {8, 8}, true},
    {"three-equal", {1, 1, 1}, true},
    {"three-descending", {8, 1, 0.125}, true},
    {"three-ascending", {0.125, 1, 8}, true},
    {"three-uniform-heavy", {8, 8, 8}, true},
    {"two-floating", {1, 1}, false},
    {"three-floating", {1, 1, 1}, false},
} do
    chain(setup[1], setup[2], setup[3], 8*i, false)
    chain(setup[1], setup[2], setup[3], 8*i+4, true)
end
local free = part(-2, -8, Vector3.one, 1, false)
free.AssemblyLinearVelocity = travel
PH.trace(free, "free")
PH.run(32)
scene:Destroy()
