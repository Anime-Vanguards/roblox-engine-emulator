-- physics: frames=14 context=server tags=measurement,rod,position,mass studio-version=0.747
-- Compare how a centred rod splits positional recovery and a later axial impact.
local group = Instance.new("Folder", workspace)
local gravity = workspace.Gravity
workspace.Gravity = 24
local index = 0

local function pair(label, length, gap, densityA, densityB, reverse)
    index += 1
    local function cube(name, x, density)
        local part = PH.part({
            Name = label .. name, Position = Vector3.new(x, 0, index * 6), Size = Vector3.one,
            CanCollide = false, CanTouch = false, CustomPhysicalProperties = PhysicalProperties.new(density, 0, 0),
        }, group)
        part:SetNetworkOwner(nil)
        part.AssemblyLinearVelocity = Vector3.zAxis * 12
        PH.trace(part, label .. name)
        PH.note(label .. name .. ".mass", part.AssemblyMass)
        return part
    end
    local a, b = cube(".a", 0, densityA), cube(".b", gap, densityB)
    local u, v = Instance.new("Attachment", a), Instance.new("Attachment", b)
    local rod = Instance.new("RodConstraint")
    rod.Attachment0 = if reverse then v else u
    rod.Attachment1 = if reverse then u else v
    rod.Length, rod.Parent = length, a
    PH.note(label .. ".length", rod.Length)
    PH.at(8, function()
        b.AssemblyLinearVelocity += Vector3.xAxis * 8
    end)
end

for _, mass in { 0.125, 0.5, 1, 2, 3, 8, 27 } do
    local label = "mass" .. tostring(mass)
    pair(label, 5, 2, mass, 1, false)
    pair(label .. "Reverse", 5, 2, mass, 1, true)
end
for _, gapError in { 0, 0.01, 0.025, 0.05, 0.075, 0.1, 0.125, 0.15, 0.2, 0.25, 0.3, 0.5 } do
    pair("gap" .. tostring(gapError), 5, 5 + gapError, 1, 1, false)
end
for _, target in { 0, 0.01, 0.05, 0.1, 0.19, 0.2, 0.21, 0.25 } do
    pair("target" .. tostring(target), target, 0.25, 1, 1, false)
end

PH.run(14)
group:Destroy()
workspace.Gravity = gravity
