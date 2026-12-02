-- physics: frames=46 context=server tags=measurement,contact,hinge,ball-socket,universal,touch,assembly studio-version=0.747
-- Move the joint onto welded marker parts while keeping both solids and the joint frame fixed.
game:GetService("Players").CharacterAutoLoads = false
workspace.Gravity = 0
local scene = Instance.new("Folder", workspace)

local function measure(className, variant, z)
    local name = className .. "-" .. variant
    local frame = CFrame.new(0, 40, z)
    local function solid(suffix, cf, fixed)
        return PH.part({ Name = name .. "-" .. suffix, Size = Vector3.new(2.4, 0.6, 0.6),
            CFrame = cf, Anchored = fixed }, scene)
    end
    local base = solid("base", frame, true)
    local body = solid("body", frame * CFrame.new(0.15, 0.38, 0) * CFrame.Angles(0, 0, 0.12), false)
    local function marker(parent)
        local mark = PH.part({ Name = parent.Name .. "-mark", Size = Vector3.one * 0.2,
            CFrame = parent.CFrame * CFrame.new(0, 2, 0), Massless = true,
            CanCollide = false, CanTouch = false, CanQuery = true }, scene)
        local w = Instance.new("WeldConstraint")
        w.Part0, w.Part1, w.Parent = parent, mark, parent
        return mark
    end
    local baseMark, bodyMark = marker(base), marker(body)
    body.RootPriority = 127
    body:SetNetworkOwner(nil)
    local baseEnd = if variant == "both-markers" then baseMark else base
    local bodyEnd = if variant == "direct" then body else bodyMark
    local c
    if className == "NoCollisionConstraint" then
        c = Instance.new(className)
        c.Part0, c.Part1, c.Parent = baseEnd, bodyEnd, base
    elseif className ~= "Loose" then
        local pivot = frame * CFrame.new(-0.9, 0.15, 0)
        local axis = if className == "UniversalConstraint" then pivot * CFrame.Angles(math.pi/2, 0, 0)
            else pivot * CFrame.Angles(0, -math.pi/2, 0)
        local a, b = Instance.new("Attachment", baseEnd), Instance.new("Attachment", bodyEnd)
        a.CFrame, b.CFrame = baseEnd.CFrame:ToObjectSpace(axis), bodyEnd.CFrame:ToObjectSpace(axis)
        if className == "UniversalConstraint" then b.CFrame = b.CFrame * CFrame.Angles(math.pi/2, 0, 0) end
        c = Instance.new(className)
        c.Attachment0, c.Attachment1, c.Parent = a, b, base
    end
    PH.trace(body, name)
    PH.watch(base.Touched, name .. "-begin", function(other) return other == body end)
    PH.watch(base.TouchEnded, name .. "-end", function(other) return other == body end)
    local function report()
        PH.note(name .. "-touching", if table.find(base:GetTouchingParts(), body) then 1 else 0)
    end
    for _, ph in {2, 6, 10, 14, 18, 22, 26, 30, 34, 40, 45} do PH.at(ph, report) end
    PH.at(12, function() body.AssemblyAngularVelocity = Vector3.zAxis * -1 end)
    if c then
        PH.at(24, function() c.Enabled = false end)
        PH.at(34, function() c.Enabled = true end)
    end
end

local row = 0
for _, className in {"HingeConstraint", "BallSocketConstraint", "UniversalConstraint", "NoCollisionConstraint"} do
    for _, variant in {"direct", "mobile-marker", "both-markers"} do
        row += 1
        measure(className, variant, row * 8)
    end
end
measure("Loose", "direct", (row + 1) * 8)
PH.run(46)
