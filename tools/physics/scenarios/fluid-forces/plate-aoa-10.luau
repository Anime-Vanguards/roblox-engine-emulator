-- physics: frames=60 context=server tags=fluidforces,aerodynamics,plate,angleofattack
-- A 4x0.2x4 plate pitched 10 degrees nose-up, thrown at 40 studs/s along x. Light parts (density 0.1) with EnableFluidForces on; aerodynamics needs Workspace.FluidForces = Experimental in the place (capture --fluid-forces Experimental), the default place is the drag-free control.
local V = Vector3.new
local light = PhysicalProperties.new(0.1, 0.3, 0.5, 1, 1)

local plate = PH.part({ Name = "Plate", Size = V(4, 0.2, 4) })
plate.CustomPhysicalProperties = light
plate.CFrame = CFrame.new(0, 100, 0) * CFrame.Angles(0, 0, math.rad(10))
plate.AssemblyLinearVelocity = V(40, 0, 0)
PH.trace(plate, "plate")
PH.run()
