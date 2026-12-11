-- physics: frames=60 context=server tags=fluidforces,aerodynamics,assemblies,weld,enablefluidforces
-- Two light welded gliders (density 0.1: a 4x0.6x0.6 fuselage, a 1.5x0.1x8 wing and a 0.8x0.1x3 tail plane, joined by WeldConstraints), pitched 5 degrees nose-up and thrown at 40 studs/s along x. The second glider's wing has EnableFluidForces off, so the lift and drag of one assembly can be split by part. Aerodynamics needs Workspace.FluidForces = Experimental in the place (capture --fluid-forces Experimental); the default place is the drag-free control.
local V = Vector3.new
local light = PhysicalProperties.new(0.1, 0.3, 0.5, 1, 1)

local function glider(name, z, wingFluid)
	local base = CFrame.new(0, 100, z) * CFrame.Angles(0, 0, math.rad(5))
	local function piece(suffix, size, offset)
		local p = PH.part({ Name = name .. suffix, Size = size, CanCollide = false })
		p.CustomPhysicalProperties = light
		p.CFrame = base * CFrame.new(offset)
		return p
	end
	local fuselage = piece("Fuselage", V(4, 0.6, 0.6), V(0, 0, 0))
	local wing = piece("Wing", V(1.5, 0.1, 8), V(0.4, 0.35, 0))
	local tail = piece("Tail", V(0.8, 0.1, 3), V(-1.8, 0.35, 0))
	for _, p in { wing, tail } do
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = fuselage
		weld.Part1 = p
		weld.Parent = fuselage
	end
	-- r-engine has no EnableFluidForces yet; Studio reads the flag back below.
	if not wingFluid then pcall(function() wing.EnableFluidForces = false end) end
	PH.note(name .. "-wing-fluid", tostring(select(2, pcall(function() return wing.EnableFluidForces end))))
	fuselage.AssemblyLinearVelocity = V(40, 0, 0)
	PH.trace(fuselage, name)
	PH.trace(wing, name .. "Wing")
	return fuselage
end
glider("Glider", 0, true)
glider("WingOff", 40, false)
PH.run()
