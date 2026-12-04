-- physics: frames=60 context=server tags=fluidforces,aerodynamics,ball,spin,magnus
-- Two light 2-stud balls (density 0.1) thrown at 40 studs/s along x, one with backspin (+30 rad/s about z, so spin x velocity points up) and one with topspin (-30 rad/s). Under Workspace.FluidForces = Experimental (capture --fluid-forces Experimental) a Magnus force would lift the first and push the second down; the default place is the drag-free control.
local V = Vector3.new
local light = PhysicalProperties.new(0.1, 0.3, 0.5, 1, 1)

local function ball(name, z, spin)
	local b = PH.part({ Name = name, Shape = Enum.PartType.Ball, Size = V(2, 2, 2), CanCollide = false })
	b.CustomPhysicalProperties = light
	b.Position = V(0, 100, z)
	b.AssemblyLinearVelocity = V(40, 0, 0)
	b.AssemblyAngularVelocity = V(0, 0, spin)
	PH.trace(b, name)
	return b
end
ball("Backspin", 0, 30)
ball("Topspin", 20, -30)
PH.run()
