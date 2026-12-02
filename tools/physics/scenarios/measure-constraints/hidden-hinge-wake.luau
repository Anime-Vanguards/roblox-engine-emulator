-- physics: frames=90 context=server tags=measurement,hinge,attachments,assembly,sleep studio-version=0.747
-- An enabled hinge first acquires its welded endpoint after the visible carrier has come to rest.
game:GetService("Players").CharacterAutoLoads = false
workspace.Gravity = 0
local scene = Instance.new("Folder", workspace)
local function lane(label, z, hidden)
    local function part(name, cf, fixed, queryable)
        return PH.part({ Name = name, Size = Vector3.one, CFrame = cf, Anchored = fixed,
            CanCollide = false, CanTouch = false, CanQuery = queryable }, scene)
    end
    local cf = CFrame.new(0, 40, z)
    local anchor = part(label .. "-base", cf, true, not hidden)
    local carrier = part(label .. "-carrier", cf, false, true)
    carrier.RootPriority = 127
    local marker = part(label .. "-marker", cf + Vector3.xAxis, false, not hidden)
    marker.Massless = true
    local weld = Instance.new("WeldConstraint")
    weld.Part0, weld.Part1, weld.Parent = carrier, marker, carrier
    carrier:SetNetworkOwner(nil)
    local a, b = Instance.new("Attachment", anchor), Instance.new("Attachment", marker)
    a.Position = Vector3.new(1, 0.25, 0)
    local hinge = Instance.new("HingeConstraint")
    hinge.Enabled, hinge.Attachment0, hinge.Attachment1, hinge.Parent = false, a, b, scene
    PH.trace(carrier, label .. "-carrier")
    PH.trace(marker, label .. "-marker")
    local function read()
        PH.note(label .. "-active", if hinge.Active then 1 else 0)
        PH.note(label .. "-gap", (a.WorldPosition - b.WorldPosition).Magnitude)
    end
    for _, ph in {2, 60, 69, 71, 72, 75, 80, 90} do PH.at(ph, read) end
    PH.at(70, function() hinge.Enabled = true end)
end
lane("visible", 0, false)
lane("hidden", 8, true)
PH.run(90)
