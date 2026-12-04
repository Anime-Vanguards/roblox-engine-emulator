-- physics: frames=60 context=server tags=fluidforces,aerodynamics,ball,drag
-- A 2-stud ball thrown at (40, 20, 0) studs/s. Light parts (density 0.1) with EnableFluidForces on; aerodynamics needs Workspace.FluidForces = Experimental in the place (capture --fluid-forces Experimental), the default place is the drag-free control.
local V = Vector3.new
local light = PhysicalProperties.new(0.1, 0.3, 0.5, 1, 1)

local ball = PH.part({ Name = "Ball", Shape = Enum.PartType.Ball, Size = V(2, 2, 2) })
ball.CustomPhysicalProperties = light
ball.Position = V(0, 100, 0)
ball.AssemblyLinearVelocity = V(40, 20, 0)
PH.trace(ball, "ball")
PH.run()
