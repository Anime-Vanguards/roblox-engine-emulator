-- parity: loopback place=studio
-- Player:LoadCharacter and its family (src/lua/server.luau "Characters", src/services/players.rs load_character): the session's
-- own character, then loads of the default rig (with and without the avatar's appearance), of a StarterCharacter, with a
-- HumanoidDescription, with a StarterHumanoid and StarterCharacterScripts of the probe's own. The server prints each load's wait
-- (none or some: the avatar's comes from Roblox's web), its events in the order they fire, what the new character holds, and the
-- old one's end; the client the events it sees and its refusals. The default R15 rig's body is the avatar's (assets r-engine does not
-- build), so of it only what a server makes beside the body is printed.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local Frame = 0
RunService.Heartbeat:Connect(function()
	Frame += 1
end)
local Order = {}
local function Note(Text)
	table.insert(Order, Text)
end
local function Flush(Label)
	print(Label .. ": " .. table.concat(Order, ", "))
	table.clear(Order)
end
local function Watch(Player)
	Player.CharacterAdded:Connect(function(C)
		Note("CharacterAdded")
	end)
	Player.CharacterRemoving:Connect(function()
		Note("CharacterRemoving")
	end)
	Player.CharacterAppearanceLoaded:Connect(function()
		Note("CharacterAppearanceLoaded")
	end)
	Player:GetPropertyChangedSignal("Character"):Connect(function()
		Note("Character changed")
	end)
end
workspace.ChildAdded:Connect(function(C)
	if C:IsA("Model") and C.Name == "Player" then
		Note("Workspace.ChildAdded")
	end
end)
workspace.ChildRemoved:Connect(function(C)
	if C:IsA("Model") and C.Name == "Player" then
		Note("Workspace.ChildRemoved")
	end
end)
-- the scripts and folders a character holds, in its order
local function Scripts(C)
	local Names = {}
	for _, X in C:GetChildren() do
		if X:IsA("LuaSourceContainer") or X:IsA("Folder") then
			table.insert(Names, X.ClassName .. ":" .. X.Name)
		end
	end
	return "[" .. table.concat(Names, " ") .. "]"
end
local function Kids(X)
	if X == nil then
		return "none"
	end
	local Names = {}
	for _, Child in X:GetChildren() do
		table.insert(Names, Child.ClassName .. ":" .. Child.Name)
	end
	return "[" .. table.concat(Names, " ") .. "]"
end
local Labels = { "default", "default async", "no appearance", "no appearance async", "StarterCharacter", "StarterCharacter async", "StarterCharacter with appearance", "description", "description async", "StarterHumanoid", "own Animate and Health" }
--- server
local Me = P.player()
Watch(Me)
local Deadline = os.clock() + 30
while (Me.Character == nil or not Me:HasAppearanceLoaded()) and os.clock() < Deadline do
	task.wait()
end
task.wait(0.2)
local First = Me.Character
print("first: " .. (if First then "a Model " .. First.Name .. " in " .. tostring(First.Parent) .. ", archivable " .. tostring(First.Archivable) else "none") .. ", Humanoid " .. tostring(First and First:FindFirstChildOfClass("Humanoid") ~= nil) .. ", root " .. tostring(First and First:FindFirstChild("HumanoidRootPart") ~= nil) .. ", scripts " .. (if First then Scripts(First) else ""))
table.clear(Order)
local Scripts_ = StarterPlayer:FindFirstChildOfClass("StarterCharacterScripts")
local function Make(Class, Name, Parent)
	local X = Instance.new(Class)
	X.Name = Name
	X.Parent = Parent
	return X
end
Make("Script", "S1", Scripts_)
Make("LocalScript", "L1", Scripts_)
Make("ModuleScript", "M1", Scripts_)
Make("Folder", "F1", Scripts_)
Make("ScreenGui", "Reset", game:GetService("StarterGui"))
Make("ScreenGui", "Keep", game:GetService("StarterGui")).ResetOnSpawn = false
Make("Tool", "PackTool", game:GetService("StarterPack")).RequiresHandle = false
local function Rig()
	local M = Instance.new("Model")
	M.Name = "StarterCharacter"
	local function Part(Name, Size, Y)
		local Q = Instance.new("Part")
		Q.Name = Name
		Q.Size = Size
		Q.Position = Vector3.new(0, Y, 0)
		Q.Parent = M
		return Q
	end
	local Root = Part("HumanoidRootPart", Vector3.new(2, 2, 1), 3)
	local Torso = Part("Torso", Vector3.new(2, 2, 1), 3)
	Part("Head", Vector3.new(2, 1, 1), 4.5)
	local W = Instance.new("Motor6D")
	W.Name = "RootJoint"
	W.Part0 = Root
	W.Part1 = Torso
	W.Parent = Root
	local H = Instance.new("Humanoid")
	H.WalkSpeed = 30
	H.Parent = M
	Make("Folder", "Mark", M)
	M.PrimaryPart = Root
	return M
end
local Custom
local function Case(Index, Prepare, Call, Read)
	P.meet("case " .. Index)
	Prepare()
	-- (a few frames after the meeting, so the client has started listening)
	task.wait(0.1)
	local Old = Me.Character
	local Destroyed = nil
	if Old then
		Old.Destroying:Connect(function()
			Destroyed = Frame
		end)
	end
	local Pack = Me:FindFirstChildOfClass("Backpack")
	table.clear(Order)
	local T0 = Frame
	local Ok, Err = pcall(Call)
	local Waited = Frame - T0
	local C = Me.Character
	if Read then
		Read(C)
	end
	local Root = C and C:FindFirstChild("HumanoidRootPart")
	local Humanoid = C and C:FindFirstChildOfClass("Humanoid")
	print(Labels[Index] .. ": " .. tostring(Ok) .. (if Ok then "" else " " .. P.err(Err)) .. ", waits " .. (if Waited == 0 then "no frame" else "frames") .. ", new " .. tostring(C ~= Old) .. ", in " .. tostring(C and C.Parent) .. ", named " .. tostring(C and C.Name) .. ", archivable " .. tostring(C and C.Archivable) .. ", same Backpack " .. tostring(Me:FindFirstChildOfClass("Backpack") == Pack))
	task.wait()
	Flush(Labels[Index] .. " events")
	if C then
		print(Labels[Index] .. " holds: scripts " .. Scripts(C) .. ", Humanoid " .. tostring(Humanoid ~= nil) .. (if Humanoid then " " .. Humanoid.RigType.Name .. " walk " .. Humanoid.WalkSpeed .. " display " .. Humanoid.DisplayName .. " kids " .. Kids(Humanoid) else "") .. ", root " .. tostring(Root ~= nil) .. ", primary " .. tostring(C.PrimaryPart))
	end
	print(Labels[Index] .. " pack " .. Kids(Me:FindFirstChildOfClass("Backpack")) .. ", gui " .. Kids(Me:FindFirstChildOfClass("PlayerGui")))
	task.wait(1.2)
	print(Labels[Index] .. " old: " .. (if Old == nil then "none" elseif Destroyed and Destroyed - T0 - Waited >= 55 and Destroyed - T0 - Waited <= 66 then "destroyed a second on" elseif Destroyed then "destroyed after " .. (Destroyed - T0 - Waited) .. " frames" else "kept, in " .. tostring(Old.Parent)))
	P.meet("case " .. Index .. " done")
	return C
end
Case(1, function() end, function() Me:LoadCharacter() end)
Case(2, function() end, function() Me:LoadCharacterAsync() end)
local C = Case(3, function() Me.CanLoadCharacterAppearance = false end, function() Me:LoadCharacter() end, function(Loaded)
	print("no appearance root " .. P.num(Loaded.HumanoidRootPart.Position.Y) .. ", hip " .. P.num(Loaded:FindFirstChildOfClass("Humanoid").HipHeight) .. ", Animate " .. Kids(Loaded:FindFirstChild("Animate")))
end)
local Humanoid
Case(4, function() end, function() Me:LoadCharacterAsync() end)
Custom = Rig()
C = Case(5, function() Custom.Parent = StarterPlayer end, function() Me:LoadCharacter() end, function(Loaded)
	print("StarterCharacter children " .. Kids(Loaded) .. ", root " .. P.num(Loaded.HumanoidRootPart.Position.Y) .. ", Animate " .. Kids(Loaded:FindFirstChild("Animate")))
end)
Case(6, function() end, function() Me:LoadCharacterAsync() end)
Case(7, function() Me.CanLoadCharacterAppearance = true end, function() Me:LoadCharacter() end)
Custom:Destroy()
C = Case(8, function() end, function() Me:LoadCharacterWithHumanoidDescription(Instance.new("HumanoidDescription")) end)
print("description: Body Colors " .. tostring(C:FindFirstChild("Body Colors") ~= nil) .. ", HumanoidDescription " .. tostring(C:FindFirstChildOfClass("Humanoid"):FindFirstChildOfClass("HumanoidDescription") ~= nil))
Case(9, function() end, function() Me:LoadCharacterWithHumanoidDescriptionAsync(Instance.new("HumanoidDescription")) end)
local Starter = Instance.new("Humanoid")
Starter.Name = "StarterHumanoid"
Starter.WalkSpeed = 25
Starter.MaxHealth = 250
C = Case(10, function()
	Me.CanLoadCharacterAppearance = false
	Starter.Parent = StarterPlayer
end, function() Me:LoadCharacter() end, function(Loaded)
	local Made = Loaded:FindFirstChildOfClass("Humanoid")
	print("StarterHumanoid: " .. Made.Name .. " walk " .. Made.WalkSpeed .. " max " .. Made.MaxHealth .. " health " .. Made.Health .. " rig " .. Made.RigType.Name)
end)
Starter:Destroy()
C = Case(11, function()
	Make("LocalScript", "Animate", Scripts_)
	Make("Script", "Health", Scripts_)
end, function() Me:LoadCharacter() end)
print("own Animate holds " .. Kids(C.Animate))
-- the refusals and casts
print("Blocking", P.try(Me.LoadCharacterBlocking, Me))
print("description nil", P.try(Me.LoadCharacterWithHumanoidDescription, Me))
print("description part", P.try(Me.LoadCharacterWithHumanoidDescription, Me, Instance.new("Part")))
print("description 5", P.try(Me.LoadCharacterWithHumanoidDescription, Me, 5))
print("async dot", P.try(Me.LoadCharacterAsync))
print("dot workspace", P.try(Me.LoadCharacter, workspace))
P.meet("end")
--- client
local Me = P.player()
Watch(Me)
for Index, Label in Labels do
	P.meet("case " .. Index)
	table.clear(Order)
	P.meet("case " .. Index .. " done")
	print(Label .. " events: " .. table.concat(Order, ", "))
	table.clear(Order)
	local C = Me.Character
	print(Label .. " holds: scripts " .. (if C then Scripts(C) else "none"))
end
P.meet("end")
for _, Name in { "LoadCharacter", "LoadCharacterAsync", "LoadCharacterBlocking", "LoadCharacterWithHumanoidDescription", "LoadCharacterWithHumanoidDescriptionAsync" } do
	print("client " .. Name, P.try(Me[Name], Me, Instance.new("HumanoidDescription")))
end
