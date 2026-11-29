-- A Humanoid's death: where its step is in the frame, the events' order, the joints, the neck, and what does not die. The free rigs
-- stand on a floor of their own (what physics does beside, Running's speeds and FloorMaterial, is left out)
P.sync()
local Run = game:GetService("RunService")
local IsServer = Run:IsServer()
local S = Enum.HumanoidStateType
local Spot = 0
local Log = {}
local function Note(...)
	local Parts = table.pack(...)
	for I = 1, Parts.n do
		Parts[I] = tostring(Parts[I])
	end
	table.insert(Log, table.concat(Parts, " ", 1, Parts.n))
end
local Events = { "Died", "StateChanged", "StateEnabledChanged", "HealthChanged", "MoveToFinished", "Running", "Jumping", "FreeFalling", "FallingDown", "GettingUp", "Ragdoll", "Seated", "PlatformStanding" }
local function Show(V)
	return if typeof(V) == "EnumItem" then V.Name elseif type(V) == "number" then P.num(V) else tostring(V)
end
local function Watch(H, M)
	for _, Event in Events do
		(H :: any)[Event]:Connect(function(...)
			local Args = table.pack(...)
			for I = 1, Args.n do
				Args[I] = Show(Args[I])
			end
			Note(Event, if Event == "Running" then "" else `({table.concat(Args, ",", 1, Args.n)})`, P.num(H.Health), H:GetState().Name)
		end)
	end
	H.Changed:Connect(function(Key)
		if Key ~= "FloorMaterial" and Key ~= "Parent" then
			Note("Changed", Key, Show((H :: any)[Key]))
		end
	end)
	M.DescendantRemoving:Connect(function(D)
		Note("removing", D.Name)
	end)
end
local Floors = {}
local function Rig(Options)
	Spot += 40
	local Base = CFrame.new(1200 + Spot, 50, 300)
	local M = Instance.new("Model")
	local function Part(Name, Size, At, Collide)
		local X = Instance.new("Part")
		X.Name, X.Size, X.CFrame, X.CanCollide, X.Parent = Name, Size, Base * At, Collide, M
		return X
	end
	local R = Part("HumanoidRootPart", Vector3.new(2, 2, 1), CFrame.new(0, 3, 0), false)
	R.Anchored = Options.Anchored == true
	local T = Part("Torso", Vector3.new(2, 2, 1), CFrame.new(0, 3, 0), true)
	local Head = Part("Head", Vector3.new(2, 1, 1), CFrame.new(0, 4.5, 0), true)
	local LA = Part("Left Arm", Vector3.new(1, 2, 1), CFrame.new(-1.5, 3, 0), false)
	local RA = Part("Right Arm", Vector3.new(1, 2, 1), CFrame.new(1.5, 3, 0), false)
	local LL = Part("Left Leg", Vector3.new(1, 2, 1), CFrame.new(-0.5, 1, 0), false)
	local RL = Part("Right Leg", Vector3.new(1, 2, 1), CFrame.new(0.5, 1, 0), false)
	local function Joint(Name, A, B)
		local J = Instance.new("Motor6D")
		J.Name, J.Part0, J.Part1, J.C0, J.Parent = Name, A, B, A.CFrame:ToObjectSpace(B.CFrame), A
	end
	Joint("RootJoint", R, T)
	Joint("Neck", T, Head)
	Joint("Left Shoulder", T, LA)
	Joint("Right Shoulder", T, RA)
	Joint("Left Hip", T, LL)
	Joint("Right Hip", T, RL)
	local H = Instance.new("Humanoid")
	if Options.Setup then
		Options.Setup(H, M)
	end
	H.Parent = M
	local F = Instance.new("Part")
	F.Size, F.Anchored, F.CFrame, F.Parent = Vector3.new(30, 2, 30), true, Base * CFrame.new(0, -1, 0), workspace
	Floors[M] = F
	M.Parent = workspace
	return H, M
end
local function Wait(Frames)
	for _ = 1, Frames do
		task.wait()
	end
end
local function Joints(M)
	local Names = {}
	for _, D in M:GetDescendants() do
		if D:IsA("JointInstance") then
			table.insert(Names, D.Name)
		end
	end
	table.sort(Names)
	return table.concat(Names, ",")
end
local function Case(Title, Options, Do, Warm)
	for _, Anchored in { true, false } do
		local Given = table.clone(Options)
		Given.Anchored = Anchored
		table.clear(Log)
		local H, M = Rig(Given)
		Wait(Warm or 12)
		Watch(H, M)
		Do(H, M)
		Wait(5)
		print("case", Title, if Anchored then "anchored" else "free")
		for _, Line in Log do
			print("  " .. Line)
		end
		print("  end", P.num(H.Health), H:GetState().Name, Joints(M))
		table.clear(Log)
		Floors[M]:Destroy()
		M:Destroy()
		task.wait()
	end
end
Case("Health = 0", {}, function(H) H.Health = 0 end)
Case("hurt", {}, function(H) H:TakeDamage(500) end)
Case("hurt a little", {}, function(H) H:TakeDamage(30) end)
Case("BreakJointsOnDeath off", { Setup = function(H) H.BreakJointsOnDeath = false end }, function(H) H.Health = 0 end)
Case("Dead off, then on", { Setup = function(H) H:SetStateEnabled(S.Dead, false) end }, function(H) H.Health = 0 Wait(3) Note("on") H:SetStateEnabled(S.Dead, true) end)
Case("EvaluateStateMachine off", { Setup = function(H) H.EvaluateStateMachine = false end }, function(H) H.Health = 0 end)
Case("0 and back in a frame", {}, function(H) H.Health = 0 H.Health = 100 end)
Case("0 and back by the flush", {}, function(H) H.Health = 0 task.defer(function() H.Health = 100 end) end)
Case("nan", {}, function(H) H.Health = 0 / 0 end)
Case("-0", {}, function(H) H.Health = -0 end)
Case("0.001", {}, function(H) H.Health = 0.001 end)
Case("MaxHealth 0", {}, function(H) H.MaxHealth = 0 end)
Case("sitting", {}, function(H) H.Sit = true Wait(3) H.Health = 0 end)
Case("platform standing", {}, function(H) H.PlatformStand = true Wait(3) H.Health = 0 end)
Case("at its point", {}, function(H) H:MoveTo(H.RootPart.Position) H.Health = 0 end)
Case("born at 0", { Setup = function(H) H.Health = 0 end }, function() end, 0)
Case("born hurt to -10", { Setup = function(H) H:TakeDamage(110) end }, function() end, 0)
Case("0 before the first step", {}, function(H) H.Health = 0 end, 0)
Case("50 and 0 before the first step", {}, function(H) H.Health = 50 H.Health = 0 end, 0)
Case("100 and 0 before the first step", {}, function(H) H.Health = 100 H.Health = 0 end, 0)
Case("50 and 0 before the Workspace", { Setup = function(H) H.Health = 50 H.Health = 0 end }, function() end, 0)
Case("born at 0, healed, killed", { Setup = function(H) H.Health = 0 end }, function(H) H.Health = 50 Wait(3) H.Health = 0 end)
Case("dead, healed", {}, function(H) H.Health = 0 Wait(3) Note("heal") H.Health = 50 end)
Case("dead, hurt", {}, function(H) H.Health = 0 Wait(3) Note("hurt") H:TakeDamage(10) end)
Case("dead, MaxHealth", {}, function(H) H.Health = 0 Wait(3) Note("max") H.MaxHealth = 200 end)
Case("dead, Sit", {}, function(H) H.Health = 0 Wait(3) Note("sit") H.Sit = true end)
Case("dead, out and in", {}, function(H, M) H.Health = 0 Wait(3) table.clear(Log) M.Parent = nil Note("out", H:GetState().Name) Wait(1) M.Parent = workspace Note("in", H:GetState().Name) end)
Case("dead, a clone", {}, function(H, M)
	H.Health = 0
	Wait(3)
	local C = M:Clone()
	Note("clone", C.Humanoid.Health, C.Humanoid:GetState().Name)
	C.Parent = workspace
	Wait(3)
	Note("clone", C.Humanoid.Health, C.Humanoid:GetState().Name)
	C:Destroy()
end)
Case("root destroyed", {}, function(H, M) M.HumanoidRootPart:Destroy() end)
Case("neck destroyed", {}, function(_, M) M.Torso.Neck:Destroy() end)
Case("neck off", {}, function(_, M) M.Torso.Neck.Enabled = false end)
Case("neck without its Part1", {}, function(_, M) M.Torso.Neck.Part1 = nil end)
Case("neck renamed", {}, function(_, M) M.Torso.Neck.Name = "Other" end)
Case("neck off and on in a frame", {}, function(_, M) M.Torso.Neck.Enabled = false M.Torso.Neck.Enabled = true end)
Case("head renamed", {}, function(_, M) M.Head.Name = "Skull" end)
Case("neck destroyed, RequiresNeck off", { Setup = function(H) H.RequiresNeck = false end }, function(_, M) M.Torso.Neck:Destroy() end)
Case("neck destroyed, RequiresNeck off and on", {}, function(H, M) H.RequiresNeck = false Wait(1) M.Torso.Neck:Destroy() Wait(2) H.RequiresNeck = true end)
Case("neck destroyed, Dead off", { Setup = function(H) H:SetStateEnabled(S.Dead, false) end }, function(_, M) M.Torso.Neck:Destroy() end)

-- which joint is a neck: any kind, between the head and the torso of the rig's type
local function Neck(Kind, Rig, Torso, Head)
	Spot += 20
	local M = Instance.new("Model")
	local H = Instance.new("Humanoid")
	H.RigType = Rig
	H.Parent = M
	local function Part(Name, X)
		local Q = Instance.new("Part")
		Q.Name, Q.CanCollide, Q.Size, Q.Position, Q.Anchored, Q.Parent = Name, false, Vector3.one, Vector3.new(1200 + Spot + X, 90, 200), Name == "HumanoidRootPart" and IsServer, M
		return Q
	end
	local R, T, Hd = Part("HumanoidRootPart", 0), Part(Torso, 1), Part(Head, 2)
	local A = Instance.new("Weld")
	A.Part0, A.Part1, A.Parent = R, T, R
	local J = Instance.new(Kind) :: any
	J.Name, J.Part0, J.Part1, J.Parent = "Any", T, Hd, T
	M.Parent = workspace
	Wait(4)
	J:Destroy()
	Wait(2)
	print("neck", Kind, Rig.Name, Torso, Head, if H:GetState() == S.Dead then "dead" else "alive")
	M:Destroy()
end
for _, Kind in { "Motor6D", "Weld", "WeldConstraint", "Motor", "Snap", "Glue" } do
	Neck(Kind, Enum.HumanoidRigType.R6, "Torso", "Head")
end
for _, Rig in { Enum.HumanoidRigType.R6, Enum.HumanoidRigType.R15 } do
	for _, Torso in { "Torso", "UpperTorso", "LowerTorso", "Body" } do
		Neck("Motor6D", Rig, Torso, "Head")
	end
end
Neck("Motor6D", Enum.HumanoidRigType.R6, "Torso", "Skull")

-- the step's place in the frame: a Humanoid killed from each of the frame's handlers (on a client one it moves, standing)
for _, Signal in { "PreAnimation", "Stepped", "PreSimulation", "PostSimulation", "Heartbeat" } do
	local H, M = Rig({ Anchored = IsServer })
	Wait(8)
	local Seen = {}
	local function Read(Name)
		return (Run :: any)[Name]:Connect(function()
			table.insert(Seen, `{Name}:{if H:GetState() == S.Dead then "dead" else "alive"}`)
		end)
	end
	local C1 = Read("PreAnimation")
	local C2 = Read("Stepped")
	local C3 = Read("PreSimulation")
	H.Died:Connect(function()
		table.insert(Seen, "Died")
	end)
	local Once
	Once = (Run :: any)[Signal]:Connect(function()
		Once:Disconnect()
		table.clear(Seen)
		table.insert(Seen, "killed")
		H.Health = 0
	end)
	Wait(4)
	C1:Disconnect()
	C2:Disconnect()
	C3:Disconnect()
	print("at", Signal, table.concat(Seen, " ", 1, math.min(9, #Seen)))
	Floors[M]:Destroy()
	M:Destroy()
end

-- BreakJoints takes joints out without destroying them
do
	local M = Instance.new("Model")
	local A = Instance.new("Part")
	A.Anchored = true
	A.Parent = M
	local B = Instance.new("Part")
	B.CanCollide = false
	B.Parent = M
	M.Parent = workspace
	local J = Instance.new("Weld")
	J.Part0, J.Part1, J.Parent = A, B, A
	local Child = Instance.new("Folder")
	Child.Parent = J
	local Got = {}
	J.Destroying:Connect(function() table.insert(Got, "Destroying") end)
	J.AncestryChanged:Connect(function(_, To) table.insert(Got, `Ancestry {To}`) end)
	M:BreakJoints()
	task.wait()
	print("broken", table.concat(Got, ","), J.Parent, J.Part0 == A, J.Part1 == B, J.Active, Child.Parent == J)
	print("back", P.try(function() J.Parent = A end), J.Active)
	M:Destroy()
end
