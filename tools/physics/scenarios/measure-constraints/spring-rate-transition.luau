-- physics: frames=8 context=server tags=measurement,spring,cadence studio-version=0.747
-- Cross adjacent stiffness and damping values, including new mass pairs and a fixed end.
local group = Instance.new("Folder", workspace)
local oldGravity = workspace.Gravity
workspace.Gravity = 24
local lane = 0
local function arm(name, ma, mb, k, d, cap, anchored, spin, offset, reverse)
    lane += 1
    local function part(x,mass,fixed,suffix)
        local p=PH.part({Name=name..suffix, Size=Vector3.one, Position=Vector3.new(x,0,lane*2),
            Anchored=fixed, CanCollide=false, CanTouch=false, CustomPhysicalProperties=PhysicalProperties.new(mass,0,0)},group)
        local at=Instance.new("Attachment",p)
        at.Position=Vector3.yAxis*offset
        if not fixed then
            p:SetNetworkOwner(nil)
            if spin then
                local force=Instance.new("VectorForce")
                force.Attachment0,force.ApplyAtCenterOfMass,force.RelativeTo=at,true,Enum.ActuatorRelativeTo.World
                force.Force,force.Parent=Vector3.yAxis*p.AssemblyMass*24,p
                local torque=Instance.new("Torque")
                torque.Attachment0,torque.RelativeTo=at,Enum.ActuatorRelativeTo.World
                torque.Torque,torque.Parent=Vector3.xAxis*p.AssemblyMass*2,p
            else
                p.AssemblyLinearVelocity=Vector3.zAxis*12
            end
        end
        return p,at
    end
    local a,u=part(0,ma,anchored,"a")
    local b,v=part(4,mb,false,"b")
    local spring=Instance.new("SpringConstraint")
    spring.FreeLength,spring.Stiffness,spring.Damping,spring.MaxForce=4,k,d,cap
    spring.Attachment0,spring.Attachment1=if reverse then v else u,if reverse then u else v
    spring.Parent=group
    PH.trace(b,name)
    PH.note(name..".params",string.format("%.9g %.9g %.9g %.9g %.9g %d %d %.9g %d",
        a:GetMass(),b:GetMass(),spring.Stiffness,spring.Damping,spring.MaxForce,
        if anchored then 1 else 0,if spin then 1 else 0,offset,if reverse then 1 else 0))
end
local known={
    {0.5,0.5,646.7950439453125,646.79510498046875,0.6435006260871887,0.6435006856918335},
    {0.25,1,517.43603515625,517.4360961914062,0.514800488948822,0.5148005485534668},
    {1,0.25,517.43603515625,517.4360961914062,0.514800488948822,0.5148005485534668},
    {0.25,4,608.748291015625,608.7483520507812,0.605647623538971,0.6056476831436157},
    {1,1,1293.590087890625,1293.5902099609375,1.2870012521743774,1.287001371383667},
    {2,2,2587.18017578125,2587.180419921875,2.574002504348755,2.574002742767334},
}
for i,s in known do
    for ik=1,2 do for id=1,2 do
        arm(string.format("corner%d_%d%d",i,ik,id),s[1],s[2],s[2+ik],s[4+id],64,false,false,0,false)
    end end
end
for i,m in {{0.125,0.75},{0.375,1.5},{0.75,1.5},{2,3},{8,0.125}} do
    local mu=m[1]*m[2]/(m[1]+m[2])
    for ik,km in {0.99999,1.00001} do for id,dm in {0.99999,1.00001} do
        arm(string.format("unused%d_%d%d",i,ik,id),m[1],m[2],mu*2587.18033*km,mu*2.57400258*dm,64,false,false,0,false)
    end end
end
for i,m in {0.25,0.5,1,2} do
    for ik,km in {0.99999,1.00001} do for id,dm in {0.99999,1.00001} do
        for direction=1,2 do
            arm(string.format("fixed%d_%d%d_%d",i,ik,id,direction),1,m,m*2587.18033*km,m*2.57400258*dm,64,true,true,0,direction==2)
        end
    end end
end
for i,cap in {0,0.125,64,100000} do
    for j,k in {640,656} do arm(string.format("force%d_%d",i,j),0.5,0.5,k,1,cap,false,false,0,false) end
end
for i,offset in {0,0.25,0.5} do
    for j,k in {400,550,640,656} do arm(string.format("lever%d_%d",i,j),0.5,0.5,k,1,64,false,false,offset,false) end
end
PH.run(8)
group:Destroy()
workspace.Gravity=oldGravity
