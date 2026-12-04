-- physics: frames=60 context=server tags=fluidforces,aerodynamics,enablefluidforces,globalwind
-- Probe of aerodynamic forces: a light 4x0.2x4 plate with EnableFluidForces thrown at 30 studs/s, rolled 15 degrees, the same plate with EnableFluidForces off, and a light 2-stud ball with it on. The script tries to set Workspace.FluidForces to Experimental and notes whether it could; GlobalWind turns to (0, 0, 20) at PH30.
local V = Vector3.new

PH.note("fluidforces-set", tostring((pcall(function() workspace.FluidForces = Enum.FluidForces.Experimental end))))
PH.note("fluidforces", tostring(select(2, pcall(function() return workspace.FluidForces end))))
local light = PhysicalProperties.new(0.05, 0.3, 0.5, 1, 1)
local function body(name, props, z, fluid)
	local p = PH.part(props)
	p.Name = name
	p.CustomPhysicalProperties = light
	p.CFrame = CFrame.new(0, 100, z) * CFrame.Angles(0, 0, math.rad(15))
	p.EnableFluidForces = fluid
	p.AssemblyLinearVelocity = V(30, 5, 0)
	PH.trace(p, name)
	return p
end
body("PlateOn", { Size = V(4, 0.2, 4) }, 0, true)
body("PlateOff", { Size = V(4, 0.2, 4) }, 10, false)
body("BallOn", { Shape = Enum.PartType.Ball, Size = V(2, 2, 2) }, 20, true)
PH.at(30, function() PH.note("wind-set", tostring((pcall(function() workspace.GlobalWind = V(0, 0, 20) end)))) end)
PH.run()
