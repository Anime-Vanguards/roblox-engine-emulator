-- physics: frames=36 context=server tags=fuzz,edits,measurement,spring,cadence
-- Reduction of FUZZ round-008 seed 1637 (base measure-constraints/spring-rate-brackets): only the PH16 teleport kept, LimitsEnabled switched on for every spring (default MinLength 0, MaxLength 5).
local FZ = { parts = {} }
do
	local make, trace = PH.part, PH.trace
	local function keep(p) if typeof(p) == "Instance" and p:IsA("BasePart") and not table.find(FZ.parts, p) then table.insert(FZ.parts, p) end end
	PH.part = function(props, parent) local p = make(props, parent); keep(p); return p end
	PH.trace = function(p, label) keep(p); return trace(p, label) end
end
function FZ.pick(k, free)
	local list = {}
	for _, p in FZ.parts do
		if p:IsDescendantOf(workspace) and (free == nil or p.Anchored ~= free) then table.insert(list, p) end
	end
	if #list == 0 and free ~= nil then return FZ.pick(k, nil) end
	return list[k % math.max(#list, 1) + 1]
end
local group = Instance.new("Folder", workspace)
local oldGravity = workspace.Gravity
workspace.Gravity = 24
local lane = 0
local function arm(aMass, bMass, k, d)
    lane += 1
    local name = "b" .. lane
    local function body(suffix, x, mass)
        local p = PH.part({
            Name = name .. suffix, Size = Vector3.one, Position = Vector3.new(x, 0, lane * 2),
            CanCollide = false, CanTouch = false, CustomPhysicalProperties = PhysicalProperties.new(mass, 0, 0),
        }, group)
        p:SetNetworkOwner(nil)
        p.AssemblyLinearVelocity = Vector3.zAxis * 12
        return p
    end
    local a, b = body("a", 0, aMass), body("b", 4, bMass)
    local spring = Instance.new("SpringConstraint")
    spring.FreeLength, spring.Stiffness, spring.Damping, spring.MaxForce = 4, k, d, 64
    spring.LimitsEnabled = true
    spring.Attachment0, spring.Attachment1 = Instance.new("Attachment", a), Instance.new("Attachment", b)
    spring.Parent = group
    PH.trace(a, name)
    PH.note(name .. ".params", string.format("%.9g %.9g %.9g %.9g", a.AssemblyMass, b.AssemblyMass, spring.Stiffness, spring.Damping))
end

for j = 0, 64 do arm(0.5, 0.5, 640 + j/4, 96) end
for _, m in {{0.25, 1}, {1, 0.25}, {0.25, 4}, {1, 1}, {2, 2}} do
    local scale = 4 * m[1] * m[2] / (m[1]+m[2])
    for k = 640, 656, 2 do arm(m[1], m[2], k*scale, 96*scale) end
end
for _, k in {656, 768, 4096, 25000} do
    for j = 3, 32 do arm(0.5, 0.5, k, j/32) end
end
for _, m in {{0.25, 1}, {1, 0.25}, {0.25, 4}, {1, 1}, {2, 2}} do
    local scale = 4 * m[1] * m[2] / (m[1]+m[2])
    for j = 1, 8 do arm(m[1], m[2], 4096*scale, j/8*scale) end
end
PH.at(16, function() local t = FZ.pick(10, false) if not t then return end t.CFrame = CFrame.new(t.Position + Vector3.new(0, -4, 3)) * CFrame.Angles(math.rad(15), math.rad(90), math.rad(90)) end)
PH.run()
group:Destroy()
workspace.Gravity = oldGravity
