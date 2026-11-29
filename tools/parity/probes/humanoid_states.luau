-- Humanoid:ChangeState, GetState, SetStateEnabled, GetStateEnabled, and Sit, PlatformStand and EvaluateStateMachine beside them. The free
-- rigs stand on a floor of their own; what physics decides (the speeds, FloorMaterial, the states it moves on to) is left out
P.sync()
local Run = game:GetService("RunService")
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
local Events = { "Died", "StateChanged", "StateEnabledChanged", "HealthChanged", "Running", "Jumping", "FreeFalling", "FallingDown", "GettingUp", "Ragdoll", "Seated", "PlatformStanding" }
local function Show(V)
	return if typeof(V) == "EnumItem" then V.Name elseif type(V) == "number" then P.num(V) else tostring(V)
end
local function Watch(H)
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
end
local function Wait(Frames)
	for _ = 1, Frames do
		task.wait()
	end
end
local Floors = {}
local function Rig(Anchored, Place)
	Spot += 40
	local Base = CFrame.new(1200 + Spot, 50, 800)
	local M = Instance.new("Model")
	local function Part(Name, Size, At, Collide)
		local X = Instance.new("Part")
		X.Name, X.Size, X.CFrame, X.CanCollide, X.Parent = Name, Size, Base * At, Collide, M
		return X
	end
	local R = Part("HumanoidRootPart", Vector3.new(2, 2, 1), CFrame.new(0, 3, 0), false)
	R.Anchored = Anchored
	local T = Part("Torso", Vector3.new(2, 2, 1), CFrame.new(0, 3, 0), true)
	local Head = Part("Head", Vector3.new(2, 1, 1), CFrame.new(0, 4.5, 0), true)
	local LL = Part("Left Leg", Vector3.new(1, 2, 1), CFrame.new(-0.5, 1, 0), false)
	local RL = Part("Right Leg", Vector3.new(1, 2, 1), CFrame.new(0.5, 1, 0), false)
	for _, Pair in { { "RootJoint", R, T }, { "Neck", T, Head }, { "Left Hip", T, LL }, { "Right Hip", T, RL } } do
		local J = Instance.new("Motor6D")
		J.Name, J.Part0, J.Part1, J.C0, J.Parent = Pair[1] :: any, Pair[2], Pair[3], Pair[2].CFrame:ToObjectSpace(Pair[3].CFrame), Pair[2]
	end
	local H = Instance.new("Humanoid")
	H.Parent = M
	local F = Instance.new("Part")
	F.Size, F.Anchored, F.CFrame, F.Parent = Vector3.new(30, 2, 30), true, Base * CFrame.new(0, -1, 0), workspace
	Floors[M] = F
	M.Parent = Place or workspace
	return H, M
end
local function Clean(H)
	local M = H.Parent
	if M and M ~= workspace then
		if Floors[M] then
			Floors[M]:Destroy()
		end
		M:Destroy()
	else
		H:Destroy()
	end
end

-- arguments
local H = Instance.new("Humanoid") :: any
local Args = { { "none" }, { "nil", nil }, { "item", S.Jumping }, { "3", 3 }, { "9", 9 }, { "17", 17 }, { "18", 18 }, { "18.9", 18.9 }, { "19", 19 }, { "-0.5", -0.5 }, { "-1", -1 }, { "1.5", 1.5 }, { "nan", 0 / 0 }, { "inf", math.huge }, { "str", "Jumping" }, { "str lower", "jumping" }, { "str number", "3" }, { "str other", "Nope" }, { "table", {} }, { "dict", { a = 1 } }, { "bool", true }, { "other enum", Enum.Material.Air }, { "instance", workspace }, { "vector", Vector3.one } }
for Index, A in Args do
	local None = Index == 1
	H:SetStateEnabled(S.Jumping, true)
	H:SetStateEnabled(S.Ragdoll, true)
	print("argument", A[1], "|", if None then P.try(function() return select("#", H:ChangeState()) end) else P.try(function() return select("#", H:ChangeState(A[2])) end), "|",
		if None then P.try(function() return select("#", H:SetStateEnabled()) end) else P.try(function() return select("#", H:SetStateEnabled(A[2], false)) end), "|",
		if None then P.try(function() return H:GetStateEnabled() end) else P.try(function() return H:GetStateEnabled(A[2]) end), H:GetStateEnabled(S.Jumping), H:GetStateEnabled(S.Ragdoll))
end
print("self", P.try(function() H.ChangeState() end), P.try(function() H.ChangeState(workspace, 1) end), P.try(function() H.GetState() end))
print("aliases", P.try(function() return H:getState() end), P.try(function() return H:changeState(3) end), P.try(function() return H:GetState(5) end))
for _, V in { { "nil", nil }, { "1", 1 }, { "0", 0 }, { "0.5", 0.5 }, { "-1", -1 }, { "nan", 0 / 0 }, { "true", "true" }, { "False", "False" }, { "x", "x" }, { "empty", "" }, { "text 0", "0" }, { "table", {} }, { "instance", workspace }, { "enum", Enum.Material.Air } } do
	H:SetStateEnabled(S.Swimming, true)
	print("switch", V[1], P.try(function() H:SetStateEnabled(S.Swimming, V[2]) end), H:GetStateEnabled(S.Swimming))
end
print("order", P.try(function() H:SetStateEnabled("Nope", {}) end), P.try(function() H:SetStateEnabled({}, nil) end), P.try(function() H:SetStateEnabled(S.Swimming) end))
for _, Item in S:GetEnumItems() do
	local X = Instance.new("Humanoid")
	local Got = {}
	X.StateEnabledChanged:Connect(function(State, On)
		table.insert(Got, `{State.Name}={On}`)
	end)
	X:SetStateEnabled(Item, false)
	X:SetStateEnabled(Item, false)
	local Off = X:GetStateEnabled(Item)
	local Copy = X:Clone():GetStateEnabled(Item)
	X:SetStateEnabled(Item, true)
	task.wait()
	print("enabled", Item.Name, Off, X:GetStateEnabled(Item), "clone", Copy, table.concat(Got, " "))
end

-- requests: refused outside the Workspace, without a root, and by a root anchored since it came
local function Loose()
	return Instance.new("Humanoid")
end
local function InWorkspace()
	local X = Instance.new("Humanoid")
	X.Parent = workspace
	return X
end
local function Rootless()
	local M = Instance.new("Model")
	local X = Instance.new("Humanoid")
	X.Parent = M
	M.Parent = workspace
	return X
end
for _, Build in { { "loose", Loose }, { "workspace", InWorkspace }, { "no root", Rootless }, { "anchored", function() return (Rig(true)) end }, { "stored", function() return (Rig(false, game:GetService("ReplicatedStorage"))) end } } do
	local X = (Build[2] :: any)()
	Wait(6)
	table.clear(Log)
	Watch(X)
	for _, Item in S:GetEnumItems() do
		X:ChangeState(Item)
		Wait(1)
	end
	Wait(2)
	print("refused", Build[1], X:GetState().Name, X.Health, table.concat(Log, "; "))
	Clean(X)
end

local function Case(Title, Anchored, Do, Frames, Warm)
	table.clear(Log)
	local X, M = Rig(Anchored)
	Wait(Warm or 12)
	Watch(X)
	Note("at", X:GetState().Name)
	Do(X, M)
	Note("asked", X:GetState().Name)
	Wait(Frames or 4)
	print("case", Title, if Anchored then "anchored" else "free")
	for _, Line in Log do
		print("  " .. Line)
	end
	print("  end", P.num(X.Health), X:GetState().Name, X.Sit, X.PlatformStand)
	table.clear(Log)
	Clean(X)
	task.wait()
end
for _, Item in { S.FallingDown, S.GettingUp, S.Running, S.RunningNoPhysics, S.StrafingNoPhysics, S.Seated, S.PlatformStanding, S.Dead, S.Physics, S.None } do
	Case(`to {Item.Name}`, false, function(X) X:ChangeState(Item) end)
	Case(`to {Item.Name}, switched off`, false, function(X) X:SetStateEnabled(Item, false) X:ChangeState(Item) end)
	if Item ~= S.Physics then
		Case(`Physics to {Item.Name}`, false, function(X) X:ChangeState(S.Physics) Wait(3) Note("then") X:ChangeState(Item) end)
	end
end
for _, Item in { S.Running, S.Physics, S.GettingUp } do
	Case(`Dead to {Item.Name}`, false, function(X) X.BreakJointsOnDeath = false X.Health = 0 Wait(3) Note("then") X:ChangeState(Item) end)
	Case(`Dead, healed, to {Item.Name}`, false, function(X) X.BreakJointsOnDeath = false X.Health = 0 Wait(3) Note("then") X.Health = 50 X:ChangeState(Item) end)
end
Case("two in a frame", false, function(X) X:ChangeState(S.FallingDown) X:ChangeState(S.Physics) end)
Case("two in a frame, the last the same", false, function(X) X:ChangeState(S.Physics) X:ChangeState(S.Running) end)
Case("two in a frame, the last None", false, function(X) X:ChangeState(S.Physics) X:ChangeState(S.None) end)
Case("and killed", false, function(X) X.BreakJointsOnDeath = false X:ChangeState(S.Physics) X.Health = 0 end)
Case("killed and asked", false, function(X) X.BreakJointsOnDeath = false X.Health = 0 X:ChangeState(S.Physics) end)
Case("before the first step", false, function(X) X:ChangeState(S.Physics) end, 4, 0)
Case("out and in again", false, function(X, M) X:ChangeState(S.Physics) M.Parent = nil Note("out", X:GetState().Name) M.Parent = workspace Note("in", X:GetState().Name) end)
for _, Anchored in { true, false } do
	Case("birth", Anchored, function() end, 5, 0)
	Case("birth, FallingDown off", Anchored, function(X) X:SetStateEnabled(S.FallingDown, false) end, 5, 0)
	Case("birth, Running off", Anchored, function(X) X:SetStateEnabled(S.Running, false) end, 5, 0)
	Case("birth, sitting", Anchored, function(X) X.Sit = true end, 5, 0)
	Case("birth, platform standing", Anchored, function(X) X.PlatformStand = true end, 5, 0)
	Case("Sit", Anchored, function(X) X.Sit = true Wait(3) Note("off") X.Sit = false end)
	Case("PlatformStand", Anchored, function(X) X.PlatformStand = true Wait(3) Note("off") X.PlatformStand = false end)
	Case("Sit and PlatformStand", Anchored, function(X) X.Sit = true X.PlatformStand = true end)
	Case("PlatformStand, then Sit", Anchored, function(X) X.PlatformStand = true Wait(3) X.Sit = true end)
	Case("Sit, Seated off", Anchored, function(X) X:SetStateEnabled(S.Seated, false) X.Sit = true end)
	Case("PlatformStand, switched off", Anchored, function(X) X:SetStateEnabled(S.PlatformStanding, false) X.PlatformStand = true end)
	Case("PlatformStand, asked Running", Anchored, function(X) X.PlatformStand = true Wait(3) X:ChangeState(S.Running) end)
	Case("EvaluateStateMachine off, asked", Anchored, function(X) X.EvaluateStateMachine = false Note("off", X:GetState().Name) X:ChangeState(S.Physics) Note("physics", X:GetState().Name) X:ChangeState(S.Running) end)
	Case("EvaluateStateMachine off and on", Anchored, function(X) X.EvaluateStateMachine = false X:ChangeState(S.Physics) Wait(3) X.EvaluateStateMachine = true end)
	Case("EvaluateStateMachine off at birth", Anchored, function(X) X.EvaluateStateMachine = false Wait(3) Note("on") X.EvaluateStateMachine = true end, 5, 0)
	Case("EvaluateStateMachine off, asked Dead", Anchored, function(X) X.EvaluateStateMachine = false X:ChangeState(S.Dead) end)
	Case("EvaluateStateMachine off, Sit", Anchored, function(X) X.EvaluateStateMachine = false X.Sit = true end)
end
Case("upright, asked", true, function(X) X:SetStateEnabled(S.FallingDown, false) X.Parent.Parent = nil X.Parent.Parent = workspace Wait(3) X:ChangeState(S.Physics) end)
Case("upright, FallingDown on again", true, function(X) X:SetStateEnabled(S.FallingDown, false) X.Parent.Parent = nil X.Parent.Parent = workspace Wait(3) Note("on") X:SetStateEnabled(S.FallingDown, true) end)
Case("Physics, Sit", false, function(X) X:ChangeState(S.Physics) Wait(3) X.Sit = true end)
Case("Physics, PlatformStand", false, function(X) X:ChangeState(S.Physics) Wait(3) X.PlatformStand = true end)
Case("FallingDown, Sit", false, function(X) X:ChangeState(S.FallingDown) Wait(3) X.Sit = true end)
Case("Seated, asked Physics", false, function(X) X.Sit = true Wait(3) X:ChangeState(S.Physics) end)
Case("anchored later", false, function(X) X.RootPart.Anchored = true Wait(4) X:ChangeState(S.Physics) end)
Case("anchored in the frame it is asked", false, function(X) X:ChangeState(S.Physics) X.RootPart.Anchored = true end)
Case("let go", true, function(X) X.RootPart.Anchored = false Wait(4) X:ChangeState(S.Physics) end)
do
	local X = Instance.new("Humanoid")
	table.clear(Log)
	Watch(X)
	X.EvaluateStateMachine = false
	X:ChangeState(S.Physics)
	task.wait()
	print("loose, EvaluateStateMachine off", X:GetState().Name, table.concat(Log, "; "))
end
