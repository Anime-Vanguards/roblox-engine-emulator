-- physics: frames=156 context=server tags=measurement,spring,cadence studio-version=0.747
-- New pairs test successive floating-point midpoints. Print both states used to choose each half interval.
local group = Instance.new("Folder", workspace)
local oldGravity = workspace.Gravity
workspace.Gravity = 24
local lanes = {}
local function lane(a, b, parameter, fixed)
    local scale = 4*a*b/(a+b)
    local k = parameter == "k"
    table.insert(lanes, {a=a, b=b, parameter=parameter, fixed=fixed*scale,
        low=(if k then 640 else 0.5)*scale, high=(if k then 656 else 0.8)*scale})
end
for _, m in {{0.5, 0.5}, {0.25, 1}, {1, 0.25}, {0.25, 4}, {1, 1}, {2, 2}} do
    lane(m[1], m[2], "k", 96)
    lane(m[1], m[2], "d", 4096)
end
lane(0.5, 0.5, "k", 0.65625)
lane(0.5, 0.5, "k", 2)
lane(0.5, 0.5, "d", 656)
lane(0.5, 0.5, "d", 25000)
local function endpoint(name, x, z, mass, parent)
    local p=PH.part({Name=name, Position=Vector3.new(x, 0, z), Size=Vector3.one,
        CanCollide=false, CanTouch=false, CustomPhysicalProperties=PhysicalProperties.new(mass,0,0)},parent)
    p:SetNetworkOwner(nil)
    p.AssemblyLinearVelocity = Vector3.zAxis * 12
    return p
end
local witness=endpoint("clock", -8, 0, 1, group)
PH.trace(witness,"clock")
for j=0,25 do
    local start=1+j*6
    PH.at(start,function()
        for i,s in lanes do
            s.folder=Instance.new("Folder",group)
            s.p=endpoint("a",0,i*3,s.a,s.folder)
            local b=endpoint("b",4,i*3,s.b,s.folder)
            local middle=(s.low+s.high)/2
            local k = if s.parameter=="k" then middle else s.fixed
            local d = if s.parameter=="d" then middle else s.fixed
            local spring=Instance.new("SpringConstraint")
            spring.Stiffness,spring.Damping,spring.FreeLength,spring.MaxForce=k,d,4,64
            spring.Attachment0,spring.Attachment1=Instance.new("Attachment",s.p),Instance.new("Attachment",b)
            spring.Parent=s.folder
            s.k,s.d,s.massA,s.massB=spring.Stiffness,spring.Damping,s.p.AssemblyMass,b.AssemblyMass
        end
    end)
    PH.at(start+4,function()
        for _,s in lanes do s.y,s.v=s.p.Position.Y,s.p.AssemblyLinearVelocity.Y end
    end)
    PH.at(start+5,function()
        for i,s in lanes do
            local y,v=s.p.Position.Y,s.p.AssemblyLinearVelocity.Y
            local moment=(y-s.y-s.v/60)*(-240*240/24)
            local measured=if s.parameter=="k" then s.k else s.d
            PH.note("search"..i,string.format("%s %.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g",
                s.parameter,s.massA,s.massB,s.k,s.d,s.y,s.v,y,v))
            if moment < 11 then s.high=measured else s.low=measured end
            s.folder:Destroy()
        end
    end)
end
PH.run(156)
group:Destroy()
workspace.Gravity=oldGravity
