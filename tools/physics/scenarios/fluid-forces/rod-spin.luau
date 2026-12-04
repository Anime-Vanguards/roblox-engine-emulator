-- physics: frames=60 context=server tags=fluidforces,aerodynamics,rod,spin
-- A 0.4x12x0.4 rod tumbling end over end at 10 rad/s about z while thrown at 20 studs/s along x. Light parts (density 0.1) with EnableFluidForces on; aerodynamics needs Workspace.FluidForces = Experimental in the place (capture --fluid-forces Experimental), the default place is the drag-free control.
local V = Vector3.new
local light = PhysicalProperties.new(0.1, 0.3, 0.5, 1, 1)

local rod = PH.part({ Name = "Rod", Size = V(0.4, 12, 0.4) })
rod.CustomPhysicalProperties = light
rod.Position = V(0, 100, 0)
rod.AssemblyLinearVelocity = V(20, 0, 0)
rod.AssemblyAngularVelocity = V(0, 0, 10)
PH.trace(rod, "rod")
PH.run()
