-- physics: frames=180 context=server tags=bounce-pad,bounce,custom-properties,restitution,ball
-- A ball moving at 14 studs/s sideways drops onto the first of three elastic pads (elasticity 1, ElasticityWeight 100) set 2 studs apart and hops along them, then lands on a dead floor (elasticity 0, weight 100) past the last pad. A second lane does the same with a 1.5-stud block.
local V = Vector3.new
local P = PhysicalProperties.new
workspace.Gravity = 196.2
PH.part({ Name = "Floor", Size = V(140, 2, 30), CFrame = CFrame.new(40, -1, 0), Anchored = true, CustomPhysicalProperties = P(1, 0.4, 0, 1, 100) })
for k = 1, 3 do
	PH.part({ Name = "Pad" .. k, Size = V(8, 1, 22), CFrame = CFrame.new((k - 1) * 10, 0.5, 0), Anchored = true, Material = Enum.Material.Neon, CustomPhysicalProperties = P(1, 0.3, 1, 1, 100) })
end
local ball = PH.part({ Name = "Ball", Shape = Enum.PartType.Ball, Size = V(2, 2, 2), CFrame = CFrame.new(-2, 10, -5) })
ball.AssemblyLinearVelocity = V(14, 0, 0)
local block = PH.part({ Name = "Block", Size = V(1.5, 1.5, 1.5), CFrame = CFrame.new(-2, 10, 5) })
block.AssemblyLinearVelocity = V(14, 0, 0)
PH.trace(ball)
PH.trace(block)
PH.run()
