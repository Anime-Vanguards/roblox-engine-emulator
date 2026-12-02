-- physics: frames=12 context=server tags=movers,rocket,contact,velocity studio-version=0.747
-- The two collidable unit cubes begin with a shared face, as in fuzz/rocket-propulsion-77.
local savedGravity = workspace.Gravity
workspace.Gravity = 0
local parts = {}
local function cube(label, position)
    local body = PH.part({ Name = label })
    body.Size = Vector3.one
    if position ~= Vector3.zero then body.CFrame = CFrame.new(position) end
    body:SetNetworkOwner(nil)
    table.insert(parts, body)
    PH.trace(body, label)
    return body
end

local function launch(label, z, gap, collide, anchored, thrust)
    local body = cube(label .. ".body", Vector3.new(0, 0, z))
    local pivot = cube(label .. ".target", Vector3.new(1 + gap, 0, z))
    if not collide then body.CanCollide, pivot.CanCollide = false, false end
    if anchored then pivot.Anchored = true end
    local rocket = Instance.new("RocketPropulsion")
    if thrust then rocket.MaxThrust = thrust end
    rocket.Target = pivot
    rocket.Parent = body
    rocket:Fire()
end

launch("touch", 0, 0, true, false)
local clock = cube("clock", Vector3.new(0, 24, 0))
clock.CanCollide = false
clock.AssemblyLinearVelocity = Vector3.xAxis * 12
launch("free", 8, 0, false, false)
launch("gap", 16, 0.125, true, false)
launch("fixed", 24, 0, true, true)
launch("weakTouch", 32, 0, true, false, 16)
launch("weakFree", 40, 0, false, false, 16)
PH.run()
for _, body in parts do body:Destroy() end
workspace.Gravity = savedGravity
