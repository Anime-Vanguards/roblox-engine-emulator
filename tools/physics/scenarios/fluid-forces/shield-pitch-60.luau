-- physics: frames=60 context=server tags=fluidforces,aerodynamics,assemblies,weld,shielding
-- Shielding inside an assembly: the shield-stack-2 pair welded, upper plate pitched 60 degrees about x (occlusion by projected area). Light 4x0.2x4 plates (density 0.1) dropped from rest at y 100. Aerodynamics needs Workspace.FluidForces = Experimental in the place (capture --fluid-forces Experimental); the default place is the drag-free control.
local V = Vector3.new
local light = PhysicalProperties.new(0.1, 0.3, 0.5, 1, 1)
local function plate(name, size, cf)
	local p = PH.part({ Name = name, Size = size, CanCollide = false })
	p.CustomPhysicalProperties = light
	p.CFrame = cf
	PH.trace(p, name)
	return p
end
local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
end
local a = plate("Lower", V(4, 0.2, 4), CFrame.new(0, 100, 0))
local b = plate("Upper", V(4, 0.2, 4), CFrame.new(0, 102.2, 0) * CFrame.Angles(math.rad(60), 0, 0))
weld(a, b)
PH.run()
