-- parity: loopback place=studio
-- A client's character sounds (src/world/character_sounds.rs): the nine Sounds a client puts in its character's root part, each
-- with its values as it comes in, and what they do as the character stands, dies (the server kills it) and is loaded again; then
-- what ends them: the character's Humanoid destroyed, Character set to nil. Each change is printed with the Heartbeats since the
-- Humanoid's last state change (or the Sounds' coming); what loads when is left out (a client's own content: its frame varies).
-- The server holds none.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local function Value(X)
	if typeof(X) == "number" then
		return string.format("%.9g", X)
	elseif typeof(X) == "EnumItem" or typeof(X) == "Instance" then
		return X.Name
	elseif typeof(X) == "NumberRange" then
		return string.format("%.9g..%.9g", X.Min, X.Max)
	end
	return tostring(X)
end
local function Sounds(C)
	local Names = {}
	local Root = C and C:FindFirstChild("HumanoidRootPart")
	for _, X in (if Root then Root:GetChildren() else {}) do
		if X:IsA("Sound") then
			table.insert(Names, X.Name)
		end
	end
	return #Names .. (if #Names > 0 then " " .. table.concat(Names, ",") else "")
end
--- server
Players.CharacterAutoLoads = false
local Me = P.player()
Me.CanLoadCharacterAppearance = false
local Spawn = Instance.new("SpawnLocation")
Spawn.Anchored = true
Spawn.Size = Vector3.new(12, 1, 12)
Spawn.CFrame = CFrame.new(0, 0.5, 0)
Spawn.Parent = workspace
P.meet("ready")
Me:LoadCharacter()
P.meet("loaded")
print("sounds " .. Sounds(Me.Character))
Me.Character:FindFirstChildOfClass("Humanoid").Health = 0
P.meet("dead")
Me:LoadCharacter()
P.meet("second")
Me.Character:FindFirstChildOfClass("Humanoid"):Destroy()
P.meet("humanoid gone")
Me:LoadCharacter()
P.meet("third")
Me.Character = nil
P.meet("unset")
P.meet("end")
--- client
local Me = P.player()
local Frame, Since = 0, 0
RunService.Heartbeat:Connect(function()
	Frame += 1
end)
local PROPERTIES = { "SoundId", "Volume", "Looped", "PlaybackSpeed", "RollOffMinDistance", "RollOffMaxDistance", "RollOffMode", "Playing", "TimePosition", "Archivable", "SoundGroup", "PlayOnRemove", "PlaybackRegionsEnabled", "PlaybackRegion", "LoopRegion" }
local Characters = 0
local Current
local function Watch(S, Character)
	local Id = "c" .. Character .. "." .. S.Name
	if Character == 1 then
		local Values = {}
		for _, Name in PROPERTIES do
			table.insert(Values, Name .. "=" .. Value(S[Name]))
		end
		print(Id .. " came in to " .. S.Parent.Name .. ": " .. S.ClassName .. " " .. table.concat(Values, " "))
	else
		print(Id .. " came in to " .. S.Parent.Name)
	end
	Since = Frame
	S.Changed:Connect(function(Name)
		if Name ~= "IsLoaded" and Name ~= "TimeLength" and Name ~= "Parent" then
			print(Id .. "." .. Name .. " " .. Value(S[Name]) .. " +" .. (Frame - Since))
		end
	end)
	for _, Event in { "Played", "Paused", "Resumed", "Stopped", "Ended", "DidLoop" } do
		S[Event]:Connect(function()
			print(Id .. ":" .. Event)
		end)
	end
	S.Destroying:Connect(function()
		print(Id .. " destroyed")
	end)
end
Me.CharacterAdded:Connect(function(C)
	Characters += 1
	local Character = Characters
	print("character " .. Character .. " added: sounds " .. Sounds(C))
	C.DescendantAdded:Connect(function(X)
		if X:IsA("Sound") then
			Watch(X, Character)
		end
	end)
	local H = C:FindFirstChildOfClass("Humanoid")
	if H then
		H.StateChanged:Connect(function(Old, New)
			Since = Frame
			print("c" .. Character .. " state " .. Old.Name .. ">" .. New.Name)
		end)
	end
	Current = C
end)
Me.CharacterRemoving:Connect(function()
	print("removing")
end)
local function Frames(N)
	for _ = 1, N do
		RunService.Heartbeat:Wait()
	end
end
local function Next(Old)
	local Deadline = os.clock() + 10
	while Current == Old and os.clock() < Deadline do
		task.wait()
	end
	return Current
end
P.meet("ready")
local C = Next(nil)
Frames(30)
for _, S in C.HumanoidRootPart:GetChildren() do
	if S:IsA("Sound") then
		print(S.Name .. " after 30 frames: Playing " .. tostring(S.Playing) .. " IsLoaded " .. tostring(S.IsLoaded) .. " TimeLength " .. string.format("%.17g", S.TimeLength) .. " TimePosition " .. Value(S.TimePosition))
	end
end
P.meet("loaded")
Frames(40)
P.meet("dead")
C = Next(C)
Frames(30)
print("character " .. Characters .. ": sounds " .. Sounds(C))
P.meet("second")
Frames(20)
print("its Humanoid destroyed: sounds " .. Sounds(C))
P.meet("humanoid gone")
C = Next(C)
Frames(30)
P.meet("third")
Frames(20)
print("Character nil: sounds " .. Sounds(C) .. ", in " .. tostring(C.Parent))
P.meet("unset")
P.meet("end")
