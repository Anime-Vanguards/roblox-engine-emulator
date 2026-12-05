-- physics: frames=120 context=server tags=rigid-constraint,assemblies,impact,joints
-- A part model whose pieces are held on by RigidConstraints instead of welds: a 2 x 2 x 1 torso with two collidable 1 x 2 x 1 arm pieces and a 1.2-stud head ball, each on a RigidConstraint through offset attachments. It is thrown at (20, 30, 5) studs/s with spin and tumbles to rest on a floor.
local V = Vector3.new
workspace.Gravity = 196.2
PH.part({ Name = "Floor", Size = V(80, 2, 60), CFrame = CFrame.new(10, -1, 0), Anchored = true })
local torso = PH.part({ Name = "Torso", Size = V(2, 2, 1), CFrame = CFrame.new(0, 6, 0) })
local function hold(name, props, at)
	props.Name = name
	props.CFrame = CFrame.new(0, 6, 0) * at
	local piece = PH.part(props)
	local a0 = Instance.new("Attachment")
	a0.CFrame = at
	a0.Parent = torso
	local a1 = Instance.new("Attachment")
	a1.Parent = piece
	local rigid = Instance.new("RigidConstraint")
	rigid.Attachment0, rigid.Attachment1 = a0, a1
	rigid.Parent = piece
	PH.trace(piece)
end
hold("LeftArm", { Size = V(1, 2, 1) }, CFrame.new(-1.5, 0, 0))
hold("RightArm", { Size = V(1, 2, 1) }, CFrame.new(1.5, 0, 0) * CFrame.Angles(0, 0, 0.2))
hold("Head", { Shape = Enum.PartType.Ball, Size = V(1.2, 1.2, 1.2) }, CFrame.new(0, 1.6, 0))
torso.AssemblyLinearVelocity = V(20, 30, 5)
torso.AssemblyAngularVelocity = V(3, 1, -5)
PH.trace(torso)
PH.run()
