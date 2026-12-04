-- physics: frames=54 context=server tags=fuzz,reduction,composite,humanoid,contact,knockback studio-version=0.747
workspace.Gravity = 196.2
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Concrete })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0)
local model = Instance.new("Model")
local origin = Vector3.new(-6, 3.1, 0)
local function limb(name, size, offset, solid)
	return PH.part({ Name = name, Size = size, Position = origin + offset, CanCollide = solid }, model)
end
local function joint(name, a, b)
	local motor = Instance.new("Motor6D")
	motor.Name, motor.Part0, motor.Part1 = name, a, b
	motor.C0 = a.CFrame:ToObjectSpace(b.CFrame)
	motor.Parent = a
end
local body = limb("HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.zero, false)
body.RootPriority = 127
local torso = limb("Torso", Vector3.new(2, 2, 1), Vector3.zero, true)
joint("RootJoint", body, torso)
joint("Neck", torso, limb("Head", Vector3.new(2, 1, 1), Vector3.new(0, 1.5, 0), true))
joint("Left Shoulder", torso, limb("Left Arm", Vector3.new(1, 2, 1), Vector3.new(-1.5, 0, 0), false))
joint("Right Shoulder", torso, limb("Right Arm", Vector3.new(1, 2, 1), Vector3.new(1.5, 0, 0), false))
joint("Left Hip", torso, limb("Left Leg", Vector3.new(1, 2, 1), Vector3.new(-0.5, -2, 0), false))
joint("Right Hip", torso, limb("Right Leg", Vector3.new(1, 2, 1), Vector3.new(0.5, -2, 0), false))
local humanoid = Instance.new("Humanoid")
humanoid.RigType = Enum.HumanoidRigType.R6
humanoid.WalkSpeed, humanoid.UseJumpPower, humanoid.JumpPower = 12, true, 50
humanoid.Parent = model
model.PrimaryPart = body
model.Parent = workspace
body:SetNetworkOwner(nil)
PH.trace(body, "body")
PH.traceHumanoid(humanoid, "humanoid")
PH.watch(humanoid.StateChanged, "state")
PH.at(2, function() humanoid:Move(Vector3.new(1, 0, 0), false) end)
PH.at(8, function() body.AssemblyLinearVelocity = Vector3.new(30, 10, 10) end)
PH.run()
