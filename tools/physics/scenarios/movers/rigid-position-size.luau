-- physics: frames=8 context=server tags=movers,align-position,rigid,stepping studio-version=0.747
-- The centred position drive leaves X rotation free. A fixed torque measures each body's own steps.
local saved = workspace.Gravity
workspace.Gravity = 0
local group = Instance.new("Folder", workspace)
local x, y, z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
local lane = 0
local function part(label, size, density, position, anchored)
    local p = PH.part({Name = label, Size = size, Position = position, Anchored = anchored,
        CanCollide = false, CanTouch = false, CustomPhysicalProperties = PhysicalProperties.new(density,0,0)}, group)
    if not anchored then p:SetNetworkOwner(nil) end
    return p
end
local function arm(label, size, density, offset, pair, rotating)
    lane += 1
    local origin = z * (lane * 32)
    local p = part(label, size, density, origin, false)
    local a = Instance.new("Attachment", p)
    local c = Instance.new("AlignPosition")
    c.Attachment0, c.RigidityEnabled, c.ApplyAtCenterOfMass = a,true,true
    c.Responsiveness, c.MaxForce, c.MaxVelocity = 96,64,12
    if pair then
        local fixed = part(label .. "_anchor", Vector3.one, 1, origin + offset, true)
        c.Mode = Enum.PositionAlignmentMode.TwoAttachment
        c.Attachment1 = Instance.new("Attachment",fixed)
    else
        c.Mode, c.Position = Enum.PositionAlignmentMode.OneAttachment, origin + offset
    end
    c.Parent = p
    if rotating then
        local t = Instance.new("Torque")
        t.Attachment0, t.RelativeTo = a, Enum.ActuatorRelativeTo.World
        t.Torque = x * (p.AssemblyMass*(size.Y*size.Y + size.Z*size.Z)*2)
        t.Parent = p
    end
    PH.trace(p, label)
end
for _, mode in {{"world",false},{"pair",true}} do
    local function add(name,size,density,offset,torque)
        arm(mode[1] .. "." .. name,size,density,offset,mode[2],torque)
    end
    add("unit2", Vector3.one, 0.7, x*2, true)
    add("unit2Bare", Vector3.one, 0.7, x*2, false)
    add("unit3", Vector3.one, 0.7, x*3, true)
    add("unit24", Vector3.one, 0.7, x*24, true)
    add("diagonal", Vector3.one, 0.7, Vector3.new(0.5,22,8), true)
    add("heavy", Vector3.one, 2, x*24, true)
    add("cube2", Vector3.one*2, 0.7, x*24, true)
    add("equalMass", Vector3.one*2, 0.0875, x*24, true)
    add("longX", Vector3.new(4,1,1), 0.7, x*24, true)
    add("longY", Vector3.new(1,4,1), 0.7, x*24, true)
    add("longYAlong", Vector3.new(1,4,1), 0.7, y*24, true)
end
local clock = part("clock",Vector3.one,0.7,Vector3.new(0,40,0),false)
clock.AssemblyLinearVelocity = x*12
PH.trace(clock,"clock")
PH.run()
group:Destroy()
workspace.Gravity = saved
