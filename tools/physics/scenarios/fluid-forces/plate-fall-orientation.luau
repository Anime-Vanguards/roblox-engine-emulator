-- physics: frames=60 context=server tags=fluidforces,aerodynamics,plate,drag
-- Two light 4x0.2x4 plates (density 0.1) dropped from rest, one flat and one edge-on (rolled 90 degrees about x), so drag across the large face and across the thin edge can be told apart. Aerodynamics needs Workspace.FluidForces = Experimental in the place (capture --fluid-forces Experimental); the default place is the drag-free control.
local V = Vector3.new
local light = PhysicalProperties.new(0.1, 0.3, 0.5, 1, 1)

local function plate(name, z, roll)
	local p = PH.part({ Name = name, Size = V(4, 0.2, 4), CanCollide = false })
	p.CustomPhysicalProperties = light
	p.CFrame = CFrame.new(0, 100, z) * CFrame.Angles(math.rad(roll), 0, 0)
	PH.trace(p, name)
	return p
end
plate("Flat", 0, 0)
plate("Edge", 20, 90)
PH.run()
