-- physics: frames=180 context=server tags=far-origin,stacking,rolling,hinge,motor
-- A small play area 12,000 studs out on X and Z: a three-block stack settles on a floor, a ball rolls across it at 12 studs/s, and a door on a motor hinge swings into the stack's top block. Far from the origin a float holds fewer bits after the point, so contact and joint positions round more coarsely.
local V = Vector3.new
workspace.Gravity = 196.2
local O = V(12000, 0, -12000)
local function at(x, y, z) return CFrame.new(O + V(x, y, z)) end
PH.part({ Name = "Floor", Size = V(60, 2, 60), CFrame = at(0, -1, 0), Anchored = true })
for k = 1, 3 do
	PH.trace(PH.part({ Name = "Block" .. k, Size = V(2, 2, 2), CFrame = at(0, 1 + (k - 1) * 2.05, 0) * CFrame.Angles(0, 0.1 * k, 0) }))
end
local ball = PH.part({ Name = "Ball", Shape = Enum.PartType.Ball, Size = V(2, 2, 2), CFrame = at(-20, 1, 8) })
ball.AssemblyLinearVelocity = V(12, 0, 0)
PH.trace(ball)
local post = PH.part({ Name = "Post", Size = V(1, 8, 1), CFrame = at(6, 4, -4), Anchored = true })
local door = PH.part({ Name = "Door", Size = V(0.4, 6, 5), CFrame = at(6, 4, -1) })
local a0 = Instance.new("Attachment")
a0.CFrame = CFrame.new(0, 0, 0.5) * CFrame.Angles(0, 0, math.pi / 2)
a0.Parent = post
local a1 = Instance.new("Attachment")
a1.CFrame = CFrame.new(0, 0, -2.5) * CFrame.Angles(0, 0, math.pi / 2)
a1.Parent = door
local hinge = Instance.new("HingeConstraint")
hinge.Attachment0, hinge.Attachment1 = a0, a1
hinge.ActuatorType = Enum.ActuatorType.Motor
hinge.MotorMaxTorque = 50000
hinge.Parent = post
PH.trace(door)
PH.at(40, function() hinge.AngularVelocity = 2 end)
PH.run()
