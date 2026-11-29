-- A server's Humanoids and what each side sees of their health, states, MoveTo and deaths, the acts marked by a value that replicates
-- (Running's speeds and FloorMaterial, physics' own, are left out; a server's acts are 25 frames apart, so a frame's batch holds one)
local S = Enum.HumanoidStateType
local Log = {}
local function Note(...)
	local Parts = table.pack(...)
	for I = 1, Parts.n do
		Parts[I] = tostring(Parts[I])
	end
	table.insert(Log, table.concat(Parts, " ", 1, Parts.n))
end
local function Show(V)
	return if typeof(V) == "EnumItem" then V.Name elseif typeof(V) == "Instance" then V.Name elseif type(V) == "number" then P.num(V) else tostring(V)
end
local Events = { "Died", "StateChanged", "StateEnabledChanged", "HealthChanged", "MoveToFinished", "Running", "Jumping", "FreeFalling", "FallingDown", "GettingUp", "Ragdoll", "Seated", "PlatformStanding" }
local function Watch(H, Tag)
	for _, Event in Events do
		(H :: any)[Event]:Connect(function(...)
			local Args = table.pack(...)
			for I = 1, Args.n do
				Args[I] = Show(Args[I])
			end
			Note(Tag, Event, if Event == "Running" then "" else `({table.concat(Args, ",", 1, Args.n)})`, P.num(H.Health), H:GetState().Name)
		end)
	end
	H.Changed:Connect(function(Key)
		if Key ~= "MoveDirection" and Key ~= "FloorMaterial" and Key ~= "WalkToPoint" then
			Note(Tag, "Changed", Key, Show((H :: any)[Key]))
		end
	end)
	H.Parent.DescendantRemoving:Connect(function(D)
		Note(Tag, "removing", D.Name)
	end)
end
local Names = { "anchored", "free", "rootless" }
--- server
local Mark = Instance.new("StringValue")
Mark.Name = "HumanoidMark"
Mark.Parent = game:GetService("ReplicatedStorage")
local function Make(Name, Index)
	local Base = CFrame.new(3000 + Index * 60, 50, 0)
	local M = Instance.new("Model")
	M.Name = "Rig" .. Name
	local H = Instance.new("Humanoid")
	if Name ~= "rootless" then
		local F = Instance.new("Part")
		F.Size, F.Anchored, F.CFrame, F.Parent = Vector3.new(50, 2, 50), true, Base * CFrame.new(0, -1, 0), workspace
		local function Part(Part, Size, At, Collide)
			local X = Instance.new("Part")
			X.Name, X.Size, X.CFrame, X.CanCollide, X.Parent = Part, Size, Base * At, Collide, M
			return X
		end
		local R = Part("HumanoidRootPart", Vector3.new(2, 2, 1), CFrame.new(0, 3, 0), false)
		R.Anchored = Name == "anchored"
		local T = Part("Torso", Vector3.new(2, 2, 1), CFrame.new(0, 3, 0), true)
		local Head = Part("Head", Vector3.new(2, 1, 1), CFrame.new(0, 4.5, 0), true)
		local LL = Part("Left Leg", Vector3.new(1, 2, 1), CFrame.new(-0.5, 1, 0), false)
		local RL = Part("Right Leg", Vector3.new(1, 2, 1), CFrame.new(0.5, 1, 0), false)
		for _, Pair in { { "RootJoint", R, T }, { "Neck", T, Head }, { "Left Hip", T, LL }, { "Right Hip", T, RL } } do
			local J = Instance.new("Motor6D")
			J.Name, J.Part0, J.Part1, J.C0, J.Parent = Pair[1] :: any, Pair[2], Pair[3], Pair[2].CFrame:ToObjectSpace(Pair[3].CFrame), Pair[2]
		end
	end
	H.Parent = M
	M.Parent = workspace
	return H
end
local Hs = {}
for I, Name in Names do
	Hs[Name] = Make(Name, I)
end
P.meet("ready")
for _ = 1, 40 do
	task.wait()
end
for _, Name in Names do
	Watch(Hs[Name], Name)
end
P.meet("watched")
local function Act(Title, Do)
	Mark.Value = Title
	Note("== " .. Title)
	Do()
	for _ = 1, 25 do
		task.wait()
	end
end
for _, Name in Names do
	local H = Hs[Name]
	Act(Name .. " damage", function() H:TakeDamage(30) end)
	Act(Name .. " over the top", function() H:TakeDamage(-80) end)
	Act(Name .. " MaxHealth", function() H.MaxHealth = 200 end)
	Act(Name .. " both", function() H.MaxHealth = 300 H.Health = 250 end)
	Act(Name .. " two writes", function() H.Health = 100 H.Health = 60 end)
	Act(Name .. " switch", function() H:SetStateEnabled(S.Jumping, false) end)
	Act(Name .. " sit", function() H.Sit = true end)
	Act(Name .. " sit off", function() H.Sit = false end)
	Act(Name .. " platform", function() H.PlatformStand = true end)
	Act(Name .. " platform off", function() H.PlatformStand = false end)
	Act(Name .. " physics", function() H:ChangeState(S.Physics) end)
	Act(Name .. " here", function() H:MoveTo(if H.RootPart then H.RootPart.Position else Vector3.one) end)
	Act(Name .. " killed", function() H.Health = 0 end)
	Act(Name .. " seen", function() end)
end
for _, Line in Log do
	print(Line)
end
for _, Name in Names do
	print("last", Name, Hs[Name].Health, Hs[Name]:GetState().Name, Hs[Name]:GetStateEnabled(S.Jumping))
end
P.meet("client")
P.meet("done")
for _, Name in Names do
	print("after the client", Name, Hs[Name].Health, Hs[Name].MaxHealth, Hs[Name]:GetState().Name)
end
--- client
P.meet("ready")
local Mark = game:GetService("ReplicatedStorage"):WaitForChild("HumanoidMark")
local Hs = {}
for _, Name in Names do
	Hs[Name] = workspace:WaitForChild("Rig" .. Name):WaitForChild("Humanoid")
end
for _ = 1, 40 do
	task.wait()
end
for _, Name in Names do
	print("settled", Name, Hs[Name]:GetState().Name, Hs[Name].RootPart)
	Watch(Hs[Name], Name)
end
Mark.Changed:Connect(function()
	Note("== " .. Mark.Value)
	if string.find(Mark.Value, "seen") then
		for _, Name in Names do
			Note("state", Name, Hs[Name]:GetState().Name)
		end
	end
end)
P.meet("watched")
P.meet("client")
for _, Line in Log do
	print(Line)
end
for _, Name in Names do
	print("last", Name, Hs[Name].Health, Hs[Name]:GetState().Name, Hs[Name]:GetStateEnabled(S.Jumping))
end
-- a client's own writes and requests stay on it
for _, Name in Names do
	table.clear(Log)
	local H = Hs[Name]
	H:TakeDamage(30)
	H:ChangeState(S.Running)
	H.MaxHealth = 77
	for _ = 1, 10 do
		task.wait()
	end
	print("client's own", Name, H.Health, H.MaxHealth, H:GetState().Name, table.concat(Log, "; "))
end
P.meet("done")
