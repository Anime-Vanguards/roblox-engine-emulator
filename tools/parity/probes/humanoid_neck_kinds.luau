-- Which of a torso's joints to the head keeps a Humanoid's neck when its Neck Motor6D goes: a second joint of each kind between the
-- torso and the head, made before the Neck or after it in the Workspace (the part's one list holds constraints and Rotate joints
-- beside the rigid joints), then the Neck destroyed. The torso's GetJoints is printed before the cut
P.sync()
local IsServer = game:GetService("RunService"):IsServer()
local S = Enum.HumanoidStateType
local Spot = 0
local function Wait(Frames)
	for _ = 1, Frames do
		task.wait()
	end
end
local function Names(List)
	local Out = {}
	for _, Each in List do
		table.insert(Out, Each.Name)
	end
	return table.concat(Out, ",")
end
local function Second(Kind, T, Hd)
	local Class = if Kind == "AnimationConstraint kinematic" then "AnimationConstraint" else Kind
	local J = Instance.new(Class) :: any
	J.Name = "Second"
	if J:IsA("Constraint") then
		J.Attachment0, J.Attachment1 = Instance.new("Attachment", T), Instance.new("Attachment", Hd)
		if Class == "AnimationConstraint" then
			J.IsKinematic = Kind == "AnimationConstraint kinematic"
		end
	else
		J.Part0, J.Part1 = T, Hd
	end
	J.Parent = T
end
local function Case(Kind, Before)
	Spot += 20
	local M = Instance.new("Model")
	local H = Instance.new("Humanoid")
	H.Parent = M
	local function Part(Name, X)
		local Q = Instance.new("Part")
		Q.Name, Q.CanCollide, Q.Size, Q.Position, Q.Anchored, Q.Parent = Name, false, Vector3.one, Vector3.new(1400 + Spot + X, 90, 260), Name == "HumanoidRootPart" and IsServer, M
		return Q
	end
	local R, T, Hd = Part("HumanoidRootPart", 0), Part("Torso", 1), Part("Head", 2)
	M.Parent = workspace
	local A = Instance.new("Weld")
	A.Name, A.Part0, A.Part1, A.Parent = "Root", R, T, R
	if Before and Kind ~= "none" then
		Second(Kind, T, Hd)
	end
	local Neck = Instance.new("Motor6D")
	Neck.Name, Neck.Part0, Neck.Part1, Neck.Parent = "Neck", T, Hd, T
	if not Before and Kind ~= "none" then
		Second(Kind, T, Hd)
	end
	Wait(4)
	local Order = if Before then "before" else "after"
	print("joints", Kind, Order, Names(T:GetJoints()))
	Neck:Destroy()
	Wait(2)
	print("neck", Kind, Order, if H:GetState() == S.Dead then "dead" else "alive")
	M:Destroy()
end
for _, Kind in { "none", "Weld", "BallSocketConstraint", "HingeConstraint", "RopeConstraint", "RodConstraint", "Rotate", "RotateP", "AnimationConstraint", "AnimationConstraint kinematic", "RigidConstraint", "NoCollisionConstraint" } do
	for _, Before in { true, false } do
		Case(Kind, Before)
	end
end
