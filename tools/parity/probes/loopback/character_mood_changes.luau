-- parity: loopback place=studio core-scripts
-- What a client's mood track (src/world/character_mood.rs) needs of the character and what changes it: each case is a copy of a loaded
-- character with one thing changed, made the player's Character by the server, then a change by the server or the client. A line
-- is the mood tracks' events in order (the Animation's name and the last digits of its id), then the mood tracks playing. Last,
-- MoodsEnabled, which turns the mood off for every later character of the client. The clients run their core scripts; the copies'
-- Animate is disabled, so no other track comes and goes.
local Players = game:GetService("Players")
local IDLE = "rbxassetid://507766666"
local function New(Class, Name, Parent, Id)
	local X = Instance.new(Class)
	X.Name = Name
	if Id then
		X.AnimationId = Id
	end
	X.Parent = Parent
	return X
end
-- { name, setup of the copy on the server, the server's change, the client's change }
local CASES = {
	{ "plain" },
	{ "no FaceControls", function(M) M.Head.FaceControls:Destroy() end },
	{ "FaceControls renamed", function(M) M.Head.FaceControls.Name = "Face" end },
	{ "FaceControls in UpperTorso", function(M) M.Head.FaceControls.Parent = M.UpperTorso end },
	{ "Folder FaceControls", function(M) M.Head.FaceControls:Destroy() New("Folder", "FaceControls", M.Head) end },
	{ "no mood", function(M) M.Animate.mood:Destroy() end },
	{ "empty mood", function(M) M.Animate.mood:ClearAllChildren() end },
	{ "mood's Animation in a Folder", function(M) M.Animate.mood.Animation1.Parent = New("Folder", "F", M.Animate.mood) end },
	{ "two Animations", function(M) New("Animation", "Second", M.Animate.mood, IDLE) end },
	{ "empty id", function(M) M.Animate.mood.Animation1.AnimationId = "" end, function(M) M.Animate.mood.Animation1.AnimationId = IDLE end },
	{ "no Animator", function(M) M.Humanoid.Animator:Destroy() end, function(M) New("Animator", "Animator", M.Humanoid) end },
	{ "Animate a Folder", function(M)
		local F = New("Folder", "Animate")
		M.Animate.mood.Parent = F
		M.Animate:Destroy()
		F.Parent = M
	end },
	{ "no Animate", function(M) M.Animate:Destroy() end },
	{ "Humanoid renamed", function(M) M.Humanoid.Name = "H" end },
	{ "MoodsEnabled in the character", function(M) New("BoolValue", "MoodsEnabled", M) end },
	{ "FaceControls comes", function(M, E) E.X = M.Head.FaceControls E.X.Parent = nil end, function(M, E) E.X.Parent = M.Head end },
	{ "mood comes", function(M, E) E.X = M.Animate.mood E.X.Parent = nil end, function(M, E) E.X.Parent = M.Animate end },
	{ "the Animation comes", function(M, E) E.X = M.Animate.mood.Animation1 E.X.Parent = nil end, function(M, E) E.X.Parent = M.Animate.mood end },
	{ "Animate comes", function(M, E) E.X = M.Animate E.X.Parent = nil end, function(M, E) E.X.Parent = M end },
	{ "the Humanoid comes", function(M, E) E.X = M.Humanoid E.X.Parent = nil end, function(M, E) E.X.Parent = M end },
	{ "id changed", nil, function(M) M.Animate.mood.Animation1.AnimationId = IDLE end },
	{ "id emptied", nil, function(M) M.Animate.mood.Animation1.AnimationId = "" end },
	{ "Animation renamed", nil, function(M) M.Animate.mood.Animation1.Name = "Other" end },
	{ "Animation replaced", nil, function(M) M.Animate.mood.Animation1:Destroy() New("Animation", "New", M.Animate.mood, IDLE) end },
	{ "Animation destroyed", nil, function(M) M.Animate.mood.Animation1:Destroy() end },
	{ "Animation added", nil, function(M) New("Animation", "Second", M.Animate.mood, IDLE) end },
	{ "Folder added", nil, function(M) New("Folder", "F", M.Animate.mood) end },
	{ "mood renamed", nil, function(M) M.Animate.mood.Name = "other" end },
	{ "mood's Value", nil, function(M) M.Animate.mood.Value = "x" end },
	{ "mood destroyed", nil, function(M) M.Animate.mood:Destroy() end },
	{ "Animate destroyed", nil, function(M) M.Animate:Destroy() end },
	{ "Animate taken out", nil, function(M) M.Animate.Parent = nil end },
	{ "FaceControls destroyed", nil, function(M) M.Head.FaceControls:Destroy() end },
	{ "Head taken out", function(M) M.Humanoid.RequiresNeck = false end, function(M) M.Head.Parent = nil end },
	{ "Animator replaced", nil, function(M) M.Humanoid.Animator:Destroy() New("Animator", "Animator", M.Humanoid) end },
	{ "dead", nil, function(M) M.Humanoid.Health = 0 end },
	{ "moved out of the Workspace", nil, function(M) M.Parent = game:GetService("ReplicatedStorage") end },
	{ "client: id changed", nil, nil, function(M) M.Animate.mood.Animation1.AnimationId = IDLE end },
	{ "client: mood out and in", nil, nil, function(M) local X = M.Animate.mood X.Parent = nil task.wait(0.4) X.Parent = M.Animate end },
	{ "client: Animation out and in", nil, nil, function(M) local X = M.Animate.mood.Animation1 X.Parent = nil task.wait(0.4) X.Parent = M.Animate.mood end },
	{ "client: Animate out and in", nil, nil, function(M) local X = M.Animate X.Parent = nil task.wait(0.4) X.Parent = M end },
	{ "client: Animate destroyed", nil, nil, function(M) M.Animate:Destroy() end },
	{ "client: every track stopped", nil, nil, function(M) for _, T in M.Humanoid.Animator:GetPlayingAnimationTracks() do T:Stop() end end },
	{ "client: stopped, then id changed", nil, nil, function(M)
		for _, T in M.Humanoid.Animator:GetPlayingAnimationTracks() do
			T:Stop()
		end
		task.wait(0.4)
		M.Animate.mood.Animation1.AnimationId = IDLE
	end },
	{ "MoodsEnabled comes", nil, function(M) New("BoolValue", "MoodsEnabled", M.Animate) end },
	{ "plain after MoodsEnabled" },
	{ "id changed after MoodsEnabled", nil, function(M) M.Animate.mood.Animation1.AnimationId = IDLE end },
}
--- server
Players.CharacterAutoLoads = false
local Me = P.player()
Me.CanLoadCharacterAppearance = false
P.meet("ready")
Me:LoadCharacter()
Me.Character.Archivable = true
local Template = Me.Character:Clone()
Template.Animate.Disabled = true
P.meet("loaded")
for I, Case in CASES do
	local M = Template:Clone()
	local E = {}
	M.Name = "Case" .. I
	if Case[2] then
		Case[2](M, E)
	end
	M:PivotTo(CFrame.new(0, 20, 0))
	M.HumanoidRootPart.Anchored = true
	M.Parent = workspace
	Me.Character = M
	P.meet("made" .. I)
	if Case[3] then
		Case[3](M, E)
	end
	P.meet("changed" .. I)
end
P.meet("end")
--- client
local Me = P.player()
local Log = {}
local Seen = {}
local function Say(T)
	return T.Name .. " " .. (if T.Animation then string.sub(T.Animation.AnimationId, -3) else "nil")
end
local function Watch(A)
	A.AnimationPlayed:Connect(function(T)
		table.insert(Log, "played " .. Say(T))
		if not Seen[T] then
			Seen[T] = true
			T.Stopped:Connect(function()
				table.insert(Log, "stopped")
			end)
			T.Destroying:Connect(function()
				table.insert(Log, "destroyed")
			end)
		end
	end)
end
local function Take(C)
	local Playing = {}
	for _, X in C:GetDescendants() do
		if X:IsA("Animator") then
			for _, T in X:GetPlayingAnimationTracks() do
				table.insert(Playing, Say(T))
			end
		end
	end
	local Text = table.concat(Log, ", ")
	table.clear(Log)
	return (if Text == "" then "nothing" else Text) .. "; playing " .. #Playing .. (if #Playing > 0 then " " .. table.concat(Playing, ", ") else "")
end
local Current
Me.CharacterAdded:Connect(function(C)
	Current = C
	if string.sub(C.Name, 1, 4) ~= "Case" then
		return
	end
	for _, X in C:GetDescendants() do
		if X:IsA("Animator") then
			Watch(X)
		end
	end
	C.DescendantAdded:Connect(function(X)
		if X:IsA("Animator") then
			Watch(X)
		end
	end)
end)
P.meet("ready")
-- (a real client's core scripts start a while after it joined: the first character's mood says they have)
local Deadline = os.clock() + 20
local function Warm()
	local A = Me.Character and Me.Character:FindFirstChildOfClass("Humanoid") and Me.Character.Humanoid:FindFirstChildOfClass("Animator")
	for _, T in if A then A:GetPlayingAnimationTracks() else {} do
		if T.Animation and T.Animation.Parent and T.Animation.Parent.Name == "mood" then
			return true
		end
	end
	return false
end
while not Warm() and os.clock() < Deadline do
	task.wait()
end
print("warm " .. tostring(Warm()))
P.meet("loaded")
for I, Case in CASES do
	local Deadline = os.clock() + 10
	while not (Current and Current.Name == "Case" .. I) and os.clock() < Deadline do
		task.wait()
	end
	-- (the last case's track ends as this character comes: its events are that case's last)
	task.wait(0.4)
	local C = Current
	print(Case[1] .. ": " .. Take(C))
	P.meet("made" .. I)
	if Case[4] then
		Case[4](C)
	end
	if Case[3] or Case[4] then
		task.wait(0.5)
		print(Case[1] .. ", after: " .. Take(C))
	end
	P.meet("changed" .. I)
end
P.meet("end")
