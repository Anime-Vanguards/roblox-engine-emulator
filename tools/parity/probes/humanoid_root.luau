-- Humanoid.RootPart, where a Humanoid's state machine runs, and what dies without one
P.sync()
local Storage = game:GetService("ReplicatedStorage")
local IsServer = game:GetService("RunService"):IsServer()
local Spot = 0
local function Part(Name, Parent, Anchored, Class)
	Spot += 8
	local X = Instance.new(Class or "Part")
	X.Name = Name
	X.Anchored = Anchored ~= false
	X.CanCollide = false
	X.Position = Vector3.new(Spot, 60, -300)
	X.Parent = Parent
	return X
end
local function Name(X)
	return if X then X.Name else "nil"
end
local function Root(Title, Holder, Place, Fill)
	local M = Instance.new(Holder)
	if M:IsA("BasePart") then
		M.Anchored = true
		M.Position = Vector3.new(0, 80, -400)
	end
	local H = Instance.new("Humanoid")
	H.Parent = M
	Fill(M, H)
	local Before = H.RootPart
	M.Parent = Place
	local First = H:GetState().Name
	task.wait()
	task.wait()
	local Then = H:GetState().Name
	H.Health = 50
	H.Health = 0
	task.wait()
	task.wait()
	print("root", Title, Holder, if Place == workspace then "workspace" else Name(Place), "|", Name(Before), Name(H.RootPart), "|", First, Then, H:GetState().Name)
	M:Destroy()
end
local Fills = {
	{ "none", function() end },
	{ "HumanoidRootPart", function(M) Part("HumanoidRootPart", M) end },
	{ "Torso", function(M) Part("Torso", M) end },
	{ "UpperTorso", function(M) Part("UpperTorso", M) end },
	{ "Head", function(M) Part("Head", M) end },
	{ "primary", function(M) local X = Part("Body", M) if M:IsA("Model") then M.PrimaryPart = X end end },
	{ "Torso and root", function(M) Part("Torso", M) Part("HumanoidRootPart", M) end },
	{ "Torso primary and root", function(M) M.PrimaryPart = Part("Torso", M) Part("HumanoidRootPart", M) end },
	{ "two roots", function(M) Part("HumanoidRootPart", M).Size = Vector3.new(1, 1, 1) Part("HumanoidRootPart", M).Size = Vector3.new(3, 3, 3) end },
	{ "nested", function(M) local F = Instance.new("Folder") F.Parent = M Part("HumanoidRootPart", F) end },
	{ "a MeshPart", function(M) Part("HumanoidRootPart", M, true, "MeshPart") end },
	{ "a Folder", function(M) local F = Instance.new("Folder") F.Name = "HumanoidRootPart" F.Parent = M end },
	{ "a Folder and a Torso", function(M) local F = Instance.new("Folder") F.Name = "HumanoidRootPart" F.Parent = M Part("Torso", M) end },
	{ "under the humanoid", function(_, H) Part("HumanoidRootPart", H) end },
	{ "lower case", function(M) Part("humanoidrootpart", M) end },
	{ "Torso R15", function(M, H) H.RigType = Enum.HumanoidRigType.R15 Part("Torso", M) end },
	{ "UpperTorso R15", function(M, H) H.RigType = Enum.HumanoidRigType.R15 Part("UpperTorso", M) end },
	{ "LowerTorso R15", function(M, H) H.RigType = Enum.HumanoidRigType.R15 Part("LowerTorso", M) end },
}
for _, Each in Fills do
	Root(Each[1], "Model", workspace, Each[2])
end
for _, Holder in { "Folder", "Part", "Actor", "WorldModel" } do
	for Index = 1, 2 do
		Root(Fills[Index][1], Holder, workspace, Fills[Index][2])
	end
end
for Index = 1, 2 do
	Root(Fills[Index][1], "Model", Storage, Fills[Index][2])
	Root(Fills[Index][1], "Model", nil, Fills[Index][2])
end
for _, Class in { "WorldModel", "Actor", "Folder", "Camera" } do
	local Holder = Instance.new(Class)
	Holder.Parent = workspace
	Root("in a " .. Class, "Model", Holder, Fills[2][2])
	Holder:Destroy()
end

local function Moves(Title, Do)
	local M = Instance.new("Model")
	local H = Instance.new("Humanoid")
	H.Parent = M
	local R = Part("HumanoidRootPart", M)
	M.Parent = workspace
	for _ = 1, 4 do
		task.wait()
	end
	local Log = {}
	H.StateChanged:Connect(function(From, To)
		table.insert(Log, `{From.Name}>{To.Name}`)
	end)
	H:GetPropertyChangedSignal("RootPart"):Connect(function()
		table.insert(Log, "RootPart changed")
	end)
	local Out = Do(M, H, R)
	local Now = `{Name(H.RootPart)} {H:GetState().Name}`
	for _ = 1, 4 do
		task.wait()
	end
	print("moves", Title, "|", Out or "", "|", Now, "|", table.concat(Log, " "), "|", Name(H.RootPart), H:GetState().Name)
	M:Destroy()
end
Moves("root renamed", function(_, _, R) R.Name = "Body" end)
Moves("root out and in", function(M, H, R) R.Parent = nil local Out = `{Name(H.RootPart)} {H:GetState().Name}` task.wait() R.Parent = M return Out end)
Moves("root nested", function(M, _, R) local F = Instance.new("Folder") F.Parent = M R.Parent = F end)
Moves("root destroyed, another later", function(M, H, R) R:Destroy() task.wait() task.wait() local Out = `{Name(H.RootPart)} {H:GetState().Name}` Part("HumanoidRootPart", M) return Out end)
Moves("humanoid out and in", function(M, H) H.Parent = nil local Out = `{Name(H.RootPart)} {H:GetState().Name}` task.wait() H.Parent = M return Out end)
Moves("humanoid into another model", function(M, H) local O = Instance.new("Model") O.Parent = workspace Part("HumanoidRootPart", O) H.Parent = O task.delay(0.5, function() O:Destroy() end) end)
Moves("model within the workspace", function(M) local F = Instance.new("Folder") F.Parent = workspace M.Parent = F task.delay(0.5, function() F:Destroy() end) end)
Moves("model out and in, in a frame", function(M, H) M.Parent = nil local Out = H:GetState().Name M.Parent = workspace return Out end)
Moves("model into storage", function(M) M.Parent = Storage end)
Moves("renamed Torso", function(_, _, R) R.Name = "Torso" end)

-- an anchored assembly: the root welded to an anchored part
local function Welded(Title, RootAnchored, OtherAnchored)
	local M = Instance.new("Model")
	local H = Instance.new("Humanoid")
	H.Parent = M
	local R = Part("HumanoidRootPart", M, RootAnchored)
	local O = Part("Body", M, OtherAnchored)
	local W = Instance.new("Weld")
	W.Part0, W.Part1, W.Parent = R, O, R
	M.Parent = workspace
	for _ = 1, 3 do
		task.wait()
	end
	local Before = H:GetState().Name
	H.Health = 0
	task.wait()
	task.wait()
	print("welded", Title, Before, H:GetState().Name)
	M:Destroy()
end
Welded("root anchored", true, false)
Welded("other anchored", false, true)
Welded("both", true, true)
Welded("neither", false, false)
print("read only", P.try(function() (Instance.new("Humanoid") :: any).RootPart = nil end))
