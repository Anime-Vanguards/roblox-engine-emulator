-- parity: loopback place=studio
-- A client's own tools (src/services/tools.rs "A client's moves"): what reaches the server when the client equips and unequips its
-- player's tools itself, by Humanoid:EquipTool / UnequipTools and Parent writes, activates them, drops or removes them, puts them
-- elsewhere (an NPC model, ReplicatedStorage, the Workspace), takes a tool that is not in its Backpack, or writes a tool's
-- property; both sides' events in order. Frames are Heartbeats: a client's from its call, the server's from the arrival of a
-- remote event the client fired just before the call; 2 and more read "later".
local RunService = game:GetService("RunService")
local Storage = game:GetService("ReplicatedStorage")
local Frame = 0
local Base
local Order = {}
RunService.Heartbeat:Connect(function()
	Frame += 1
end)
local function NoteAt(Text)
	table.insert(Order, { Text, Frame })
end
local function Flush(Label)
	local Parts = {}
	for _, Entry in Order do
		local At = if Base then Entry[2] - Base else 0
		table.insert(Parts, Entry[1] .. "@" .. (if At >= 2 then "later" elseif At < 0 then "before" else tostring(At)))
	end
	print(Label .. ": " .. (if #Parts == 0 then "nothing" else table.concat(Parts, ", ")))
	table.clear(Order)
end
local Me
local C
local Pack
local function PlaceOf(X)
	local Parent = X.Parent
	if Parent == nil then
		return "nil"
	elseif Parent == C then
		return "character"
	elseif Parent == Pack then
		return "Backpack"
	end
	return Parent.Name
end
local Watched = {}
local function WatchTool(T)
	if Watched[T] then
		return
	end
	Watched[T] = true
	T.Equipped:Connect(function(Mouse)
		NoteAt(T.Name .. " Equipped " .. typeof(Mouse) .. " in " .. PlaceOf(T))
	end)
	T.Unequipped:Connect(function()
		NoteAt(T.Name .. " Unequipped in " .. PlaceOf(T))
	end)
	T.Activated:Connect(function()
		NoteAt(T.Name .. " Activated")
	end)
	T.Deactivated:Connect(function()
		NoteAt(T.Name .. " Deactivated")
	end)
	T.AncestryChanged:Connect(function(Child)
		if Child == T then
			NoteAt(T.Name .. " AncestryChanged " .. PlaceOf(T))
		end
	end)
	T.Changed:Connect(function(Name)
		if Name ~= "Parent" then
			NoteAt(T.Name .. " Changed " .. Name)
		end
	end)
	T.Destroying:Connect(function()
		NoteAt(T.Name .. " Destroying")
	end)
end
local function Listen(Holder, Label)
	Holder.ChildAdded:Connect(function(X)
		if X:IsA("Tool") then
			NoteAt(Label .. " ChildAdded " .. X.Name)
			WatchTool(X)
		end
	end)
	Holder.ChildRemoved:Connect(function(X)
		if X:IsA("Tool") then
			NoteAt(Label .. " ChildRemoved " .. X.Name)
		end
	end)
end
local function Grips()
	local Lines = {}
	for _, X in C:GetDescendants() do
		if X.Name == "RightGrip" then
			table.insert(Lines, X.Parent.Name .. ">" .. tostring(X.Part1 and X.Part1.Parent))
		end
	end
	return if #Lines == 0 then "no grip" else table.concat(Lines, " ")
end
local function Tools(Holder)
	local Names = {}
	for _, K in Holder:GetChildren() do
		if K:IsA("Tool") then
			table.insert(Names, K.Name)
		end
	end
	return "[" .. table.concat(Names, " ") .. "]"
end
local function State(Case)
	local Places = {}
	for _, Name in Case.tools do
		local T = Case.found[Name]
		table.insert(Places, Name .. " " .. (if T then PlaceOf(T) else "gone"))
	end
	return table.concat(Places, ", ") .. ", " .. Grips()
end
-- Each case: the tools the server makes for it (name, where, a handle), the server's own step before the client acts, and the
-- client's phases (label, action)
local Cases = {
	{ "EquipTool", tools = { { "A", "Backpack", true } }, phases = { "equip", "unequip" } },
	{ "Parent writes", tools = { { "A", "Backpack", true } }, phases = { "into the character", "into the Backpack" } },
	{ "no handle", tools = { { "A", "Backpack", false } }, phases = { "equip", "unequip" } },
	{ "over another", tools = { { "A", "Backpack", true }, { "B", "Backpack", false } }, phases = { "equip A", "equip B", "unequip" } },
	{ "two by Parent", tools = { { "A", "Backpack", true }, { "B", "Backpack", false } }, phases = { "A in", "B in", "unequip" } },
	{ "activate", tools = { { "A", "Backpack", true } }, phases = { "equip", "activate", "deactivate", "unequip" } },
	{ "activate unequipped", tools = { { "A", "Backpack", true } }, phases = { "activate" } },
	{ "server's equip", tools = { { "A", "Backpack", true } }, server = "equip A", phases = { "unequip", "equip", "activate" } },
	{ "drop", tools = { { "A", "Backpack", true } }, phases = { "equip", "to the Workspace" } },
	{ "Backpack to the Workspace", tools = { { "A", "Backpack", true } }, phases = { "to the Workspace" } },
	{ "Backpack to nil", tools = { { "A", "Backpack", true } }, phases = { "to nil" } },
	{ "character to nil", tools = { { "A", "Backpack", true } }, phases = { "equip", "to nil" } },
	{ "Destroy in the Backpack", tools = { { "A", "Backpack", true } }, phases = { "destroy" } },
	{ "Destroy in the character", tools = { { "A", "Backpack", true } }, phases = { "equip", "destroy" } },
	{ "Backpack to ReplicatedStorage", tools = { { "A", "Backpack", true } }, phases = { "to ReplicatedStorage" } },
	{ "into an NPC", tools = { { "A", "Backpack", false } }, phases = { "into the NPC", "back" } },
	{ "a Workspace tool", tools = { { "A", "Workspace", true } }, phases = { "equip", "unequip" } },
	{ "a ReplicatedStorage tool", tools = { { "A", "ReplicatedStorage", false } }, phases = { "into the character", "into the Backpack" } },
	{ "property writes", tools = { { "A", "Backpack", true } }, phases = { "writes", "equip with writes" } },
	{ "the client's new tool", tools = {}, phases = { "equip", "unequip" } },
	{ "a ReplicatedStorage tool by EquipTool", tools = { { "A", "ReplicatedStorage", true } }, phases = { "equip", "unequip" } },
	{ "a Workspace tool by Parent", tools = { { "A", "Workspace", true } }, phases = { "into the character", "into the Backpack" } },
	{ "a Workspace tool into the Backpack", tools = { { "A", "Workspace", true } }, phases = { "into the Backpack" } },
	{ "an NPC's tool by EquipTool", tools = { { "A", "Npc", false } }, phases = { "equip", "unequip" } },
	{ "character to ReplicatedStorage", tools = { { "A", "Backpack", true } }, phases = { "equip", "to ReplicatedStorage" } },
	{ "character to a Folder", tools = { { "A", "Backpack", true } }, phases = { "equip", "to the Folder" } },
	{ "character to the NPC", tools = { { "A", "Backpack", false } }, phases = { "equip", "to the NPC" } },
	{ "character to the Camera", tools = { { "A", "Backpack", true } }, phases = { "equip", "to the Camera" } },
	{ "equip and unequip in a frame", tools = { { "A", "Backpack", true } }, phases = { "both" } },
	{ "unequip the next frame", tools = { { "A", "Backpack", true } }, phases = { "equip, then unequip" } },
	{ "drop, CanBeDropped off", tools = { { "A", "Backpack", true, "nodrop" } }, phases = { "equip", "to the Workspace" } },
	{ "activate a tool the server has elsewhere", tools = { { "A", "ReplicatedStorage", false } }, phases = { "into the character", "activate" } },
	{ "the NPC's EquipTool", tools = { { "A", "Backpack", false } }, phases = { "NPC equips it", "NPC unequips" } },
	{ "a dropped tool picked up", tools = { { "A", "Backpack", true } }, phases = { "equip", "drop", "equip again", "unequip" } },
}
--- server
local V = Vector3.new
Me = P.player()
local Deadline = os.clock() + 30
while (Me.Character == nil or not Me:HasAppearanceLoaded()) and os.clock() < Deadline do
	task.wait()
end
local Floor = Instance.new("Part")
Floor.Name = "Floor"
Floor.Anchored = true
Floor.Size = V(512, 2, 512)
Floor.Position = V(0, -1, 0)
Floor.Parent = workspace
local function Rig(Name)
	local M = Instance.new("Model")
	M.Name = Name
	local Parts = {}
	for _, Entry in { { "HumanoidRootPart", V(2, 2, 1), V(0, 3, 0) }, { "Torso", V(2, 2, 1), V(0, 3, 0) }, { "Right Arm", V(1, 2, 1), V(1.5, 3, 0) } } do
		local Q = Instance.new("Part")
		Q.Name = Entry[1]
		Q.Size = Entry[2]
		Q.Position = Entry[3]
		Q.Parent = M
		Parts[Entry[1]] = Q
	end
	for _, Joint in { { "RootJoint", "HumanoidRootPart", "Torso" }, { "Right Shoulder", "Torso", "Right Arm" } } do
		local W = Instance.new("Motor6D")
		W.Name = Joint[1]
		W.Part0 = Parts[Joint[2]]
		W.Part1 = Parts[Joint[3]]
		W.C0 = Parts[Joint[2]].CFrame:ToObjectSpace(Parts[Joint[3]].CFrame)
		W.Parent = Parts[Joint[2]]
	end
	local H = Instance.new("Humanoid")
	H.Parent = M
	M.PrimaryPart = Parts.HumanoidRootPart
	return M
end
local Starter = Rig("StarterCharacter")
Starter.Parent = game:GetService("StarterPlayer")
Me.CanLoadCharacterAppearance = false
Me:LoadCharacter()
C = Me.Character
Pack = Me:FindFirstChildOfClass("Backpack")
local Npc = Rig("Npc")
Npc:PivotTo(CFrame.new(40, 0, 40))
Npc.Parent = workspace
Npc.HumanoidRootPart:SetNetworkOwner(nil)
local Folder = Instance.new("Folder")
Folder.Name = "Folder"
Folder.Parent = workspace
Listen(C, "character")
Listen(Pack, "Backpack")
Listen(workspace, "Workspace")
Listen(Storage, "ReplicatedStorage")
Listen(Npc, "Npc")
Listen(Folder, "Folder")
C.DescendantAdded:Connect(function(X)
	if X.Name == "RightGrip" then
		NoteAt("grip added")
	end
end)
C.DescendantRemoving:Connect(function(X)
	if X.Name == "RightGrip" then
		NoteAt("grip removing")
	end
end)
local Marks = {}
local Mark = Instance.new("RemoteEvent")
Mark.Name = "Mark"
Mark.OnServerEvent:Connect(function(_, Tag)
	Marks[Tag] = true
	Base = Frame
	NoteAt("mark")
end)
Mark.Parent = Storage
local Parents = { Backpack = Pack, Workspace = workspace, ReplicatedStorage = Storage, Npc = Npc }
P.meet("loaded")
for _, Case in Cases do
	local Label = Case[1]
	Case.found = {}
	Case.names = {}
	for _, Spec in Case.tools do
		local T = Instance.new("Tool")
		T.Name = Spec[1]
		T.RequiresHandle = Spec[3]
		if Spec[3] then
			local H = Instance.new("Part")
			H.Name = "Handle"
			H.Size = V(1, 1, 4)
			H.Position = V(-60, 5, -60)
			H.Parent = T
		end
		T.Grip = CFrame.new(0, 0, -1.5)
		if Spec[4] == "nodrop" then
			T.CanBeDropped = false
		end
		WatchTool(T)
		T.Parent = Parents[Spec[2]]
		if Spec[3] and Spec[2] == "Workspace" then
			T.Handle:SetNetworkOwner(nil)
		end
		Case.found[Spec[1]] = T
		table.insert(Case.names, Spec[1])
	end
	Case.tools = Case.names
	if Case.server == "equip A" then
		C:FindFirstChildOfClass("Humanoid"):EquipTool(Case.found.A)
	end
	task.wait(0.2)
	P.meet(Label)
	for _, Phase in Case.phases do
		local Tag = Label .. ": " .. Phase
		table.clear(Order)
		Base = nil
		P.meet(Tag)
		local Wait = os.clock() + 10
		while not Marks[Tag] and os.clock() < Wait do
			RunService.Heartbeat:Wait()
		end
		for _ = 1, 15 do
			RunService.Heartbeat:Wait()
		end
		Flush(Tag)
		print(Tag .. " then: " .. State(Case))
		P.meet(Tag .. " done")
	end
	for _, T in Case.found do
		T:Destroy()
	end
	for _, X in C:GetDescendants() do
		if X.Name == "RightGrip" then
			X:Destroy()
		end
	end
	task.wait(0.2)
	P.meet(Label .. " end")
end
P.meet("end")
--- client
Me = P.player()
P.meet("loaded")
local function Character()
	local Deadline = os.clock() + 10
	while not (Me.Character and Me.Character:FindFirstChild("Right Arm")) and os.clock() < Deadline do
		task.wait()
	end
	return Me.Character
end
C = Character()
Pack = Me:FindFirstChildOfClass("Backpack")
local Npc = workspace:WaitForChild("Npc", 10)
local Folder = workspace:WaitForChild("Folder", 10)
local Camera = workspace.CurrentCamera
local Mark = Storage:WaitForChild("Mark", 10)
Listen(C, "character")
Listen(Pack, "Backpack")
Listen(workspace, "Workspace")
Listen(Storage, "ReplicatedStorage")
Listen(Npc, "Npc")
Listen(Folder, "Folder")
Listen(Camera, "Camera")
C.DescendantAdded:Connect(function(X)
	if X.Name == "RightGrip" then
		NoteAt("grip added")
	end
end)
C.DescendantRemoving:Connect(function(X)
	if X.Name == "RightGrip" then
		NoteAt("grip removing")
	end
end)
local function Humanoid()
	return C:FindFirstChildOfClass("Humanoid")
end
local Actions = {
	["EquipTool: equip"] = function(F) Humanoid():EquipTool(F.A) end,
	["EquipTool: unequip"] = function() Humanoid():UnequipTools() end,
	["Parent writes: into the character"] = function(F) F.A.Parent = C end,
	["Parent writes: into the Backpack"] = function(F) F.A.Parent = Pack end,
	["no handle: equip"] = function(F) Humanoid():EquipTool(F.A) end,
	["no handle: unequip"] = function() Humanoid():UnequipTools() end,
	["over another: equip A"] = function(F) Humanoid():EquipTool(F.A) end,
	["over another: equip B"] = function(F) Humanoid():EquipTool(F.B) end,
	["over another: unequip"] = function() Humanoid():UnequipTools() end,
	["two by Parent: A in"] = function(F) F.A.Parent = C end,
	["two by Parent: B in"] = function(F) F.B.Parent = C end,
	["two by Parent: unequip"] = function() Humanoid():UnequipTools() end,
	["activate: equip"] = function(F) Humanoid():EquipTool(F.A) end,
	["activate: activate"] = function(F) F.A:Activate() end,
	["activate: deactivate"] = function(F) F.A:Deactivate() end,
	["activate: unequip"] = function() Humanoid():UnequipTools() end,
	["activate unequipped: activate"] = function(F) F.A:Activate() end,
	["server's equip: unequip"] = function() Humanoid():UnequipTools() end,
	["server's equip: equip"] = function(F) Humanoid():EquipTool(F.A) end,
	["server's equip: activate"] = function(F) F.A:Activate() end,
	["drop: equip"] = function(F) Humanoid():EquipTool(F.A) end,
	["drop: to the Workspace"] = function(F) F.A.Parent = workspace end,
	["Backpack to the Workspace: to the Workspace"] = function(F) F.A.Parent = workspace end,
	["Backpack to nil: to nil"] = function(F) F.A.Parent = nil end,
	["character to nil: equip"] = function(F) Humanoid():EquipTool(F.A) end,
	["character to nil: to nil"] = function(F) F.A.Parent = nil end,
	["Destroy in the Backpack: destroy"] = function(F) F.A:Destroy() end,
	["Destroy in the character: equip"] = function(F) Humanoid():EquipTool(F.A) end,
	["Destroy in the character: destroy"] = function(F) F.A:Destroy() end,
	["Backpack to ReplicatedStorage: to ReplicatedStorage"] = function(F) F.A.Parent = Storage end,
	["into an NPC: into the NPC"] = function(F) F.A.Parent = Npc end,
	["into an NPC: back"] = function(F) F.A.Parent = Pack end,
	["a Workspace tool: equip"] = function(F) Humanoid():EquipTool(F.A) end,
	["a Workspace tool: unequip"] = function() Humanoid():UnequipTools() end,
	["a ReplicatedStorage tool: into the character"] = function(F) F.A.Parent = C end,
	["a ReplicatedStorage tool: into the Backpack"] = function(F) F.A.Parent = Pack end,
	["property writes: writes"] = function(F)
		F.A.Enabled = false
		F.A.ToolTip = "tip"
		F.A.Grip = CFrame.new(0, 1, 0)
	end,
	["property writes: equip with writes"] = function(F)
		F.A.ToolTip = "again"
		Humanoid():EquipTool(F.A)
		F.A.Enabled = true
	end,
	["the client's new tool: equip"] = function(F)
		local T = Instance.new("Tool")
		T.Name = "N"
		T.RequiresHandle = false
		WatchTool(T)
		T.Parent = Pack
		F.N = T
		Humanoid():EquipTool(T)
	end,
	["the client's new tool: unequip"] = function() Humanoid():UnequipTools() end,
	["a ReplicatedStorage tool by EquipTool: equip"] = function(F) Humanoid():EquipTool(F.A) end,
	["a ReplicatedStorage tool by EquipTool: unequip"] = function() Humanoid():UnequipTools() end,
	["a Workspace tool by Parent: into the character"] = function(F) F.A.Parent = C end,
	["a Workspace tool by Parent: into the Backpack"] = function(F) F.A.Parent = Pack end,
	["a Workspace tool into the Backpack: into the Backpack"] = function(F) F.A.Parent = Pack end,
	["an NPC's tool by EquipTool: equip"] = function(F) Humanoid():EquipTool(F.A) end,
	["an NPC's tool by EquipTool: unequip"] = function() Humanoid():UnequipTools() end,
	["character to ReplicatedStorage: equip"] = function(F) Humanoid():EquipTool(F.A) end,
	["character to ReplicatedStorage: to ReplicatedStorage"] = function(F) F.A.Parent = Storage end,
	["character to a Folder: equip"] = function(F) Humanoid():EquipTool(F.A) end,
	["character to a Folder: to the Folder"] = function(F) F.A.Parent = Folder end,
	["character to the NPC: equip"] = function(F) Humanoid():EquipTool(F.A) end,
	["character to the NPC: to the NPC"] = function(F) F.A.Parent = Npc end,
	["character to the Camera: equip"] = function(F) Humanoid():EquipTool(F.A) end,
	["character to the Camera: to the Camera"] = function(F) F.A.Parent = Camera end,
	["equip and unequip in a frame: both"] = function(F)
		Humanoid():EquipTool(F.A)
		Humanoid():UnequipTools()
	end,
	["unequip the next frame: equip, then unequip"] = function(F)
		Humanoid():EquipTool(F.A)
		RunService.Heartbeat:Wait()
		Humanoid():UnequipTools()
	end,
	["drop, CanBeDropped off: equip"] = function(F) Humanoid():EquipTool(F.A) end,
	["drop, CanBeDropped off: to the Workspace"] = function(F) F.A.Parent = workspace end,
	["activate a tool the server has elsewhere: into the character"] = function(F) F.A.Parent = C end,
	["activate a tool the server has elsewhere: activate"] = function(F) F.A:Activate() end,
	["the NPC's EquipTool: NPC equips it"] = function(F) Npc:FindFirstChildOfClass("Humanoid"):EquipTool(F.A) end,
	["the NPC's EquipTool: NPC unequips"] = function() Npc:FindFirstChildOfClass("Humanoid"):UnequipTools() end,
	["a dropped tool picked up: equip"] = function(F) Humanoid():EquipTool(F.A) end,
	["a dropped tool picked up: drop"] = function(F) F.A.Parent = workspace end,
	["a dropped tool picked up: equip again"] = function(F) Humanoid():EquipTool(F.A) end,
	["a dropped tool picked up: unequip"] = function() Humanoid():UnequipTools() end,
}
for _, Case in Cases do
	local Label = Case[1]
	P.meet(Label)
	Case.found = {}
	local Names = {}
	for _, Spec in Case.tools do
		table.insert(Names, Spec[1])
		for _, Holder in { C, Pack, workspace, Storage, Npc } do
			local T = Holder:FindFirstChild(Spec[1])
			if T and T:IsA("Tool") then
				Case.found[Spec[1]] = T
				WatchTool(T)
			end
		end
	end
	if Label == "the client's new tool" then
		table.insert(Names, "N")
	end
	Case.tools = Names
	for _, Phase in Case.phases do
		local Tag = Label .. ": " .. Phase
		table.clear(Order)
		P.meet(Tag)
		Base = Frame
		Mark:FireServer(Tag)
		local Result = P.try(Actions[Tag], Case.found)
		for _ = 1, 15 do
			RunService.Heartbeat:Wait()
		end
		Flush(Tag)
		print(Tag .. " then: " .. Result .. ", " .. State(Case))
		P.meet(Tag .. " done")
	end
	P.meet(Label .. " end")
end
P.meet("end")
