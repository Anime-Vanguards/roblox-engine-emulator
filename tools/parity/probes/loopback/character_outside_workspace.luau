-- parity: loopback place=studio
-- Tools in a model outside the Workspace (src/services/tools.rs "Equipped"): a player's character the server moved to
-- ReplicatedStorage, ServerStorage or nil, or into a Folder in the Workspace, equipping a tool by EquipTool and by a Parent write;
-- an equipped character leaving the Workspace and coming back; models with a Humanoid the server keeps outside it; the client's own
-- models (in nil, ReplicatedStorage, the Camera, the Workspace). Both sides' tool events in order, and the grips.
local RunService = game:GetService("RunService")
local Storage = game:GetService("ReplicatedStorage")
local Order = {}
local function Note(Text)
	table.insert(Order, Text)
end
local function Flush(Label)
	print(Label .. ": " .. (if #Order == 0 then "nothing" else table.concat(Order, ", ")))
	table.clear(Order)
end
local Me
local function Name(X)
	if X == nil then
		return "nil"
	elseif X == Me.Character then
		return "character"
	elseif X:IsA("Backpack") then
		return "Backpack"
	end
	return X.Name
end
local function Where(X)
	return Name(X.Parent)
end
local Watched = {}
local function WatchTool(T)
	if Watched[T] then
		return
	end
	Watched[T] = true
	T.Equipped:Connect(function(Mouse)
		Note(T.Name .. " Equipped " .. typeof(Mouse) .. " in " .. Where(T))
	end)
	T.Unequipped:Connect(function()
		Note(T.Name .. " Unequipped in " .. Where(T))
	end)
	T.AncestryChanged:Connect(function(Child, Parent)
		Note(T.Name .. " AncestryChanged " .. Name(Child) .. " to " .. Name(Parent))
	end)
end
local function Grips(M)
	local Lines = {}
	for _, X in M:GetDescendants() do
		if X.Name == "RightGrip" then
			table.insert(Lines, X.Parent.Name .. ">" .. tostring(X.Part1 and X.Part1.Parent))
		end
	end
	return if #Lines == 0 then "no grip" else table.concat(Lines, " ")
end
local V = Vector3.new
local function Rig(Name)
	local M = Instance.new("Model")
	M.Name = Name
	local Parts = {}
	for _, Entry in { { "HumanoidRootPart", V(2, 2, 1), V(0, 3, 0) }, { "Torso", V(2, 2, 1), V(0, 3, 0) }, { "Right Arm", V(1, 2, 1), V(1.5, 3, 0) } } do
		local Q = Instance.new("Part")
		Q.Name = Entry[1]
		Q.Size = Entry[2]
		Q.Position = Entry[3]
		Q.Anchored = true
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
local function NewTool(Name, Handle)
	local T = Instance.new("Tool")
	T.Name = Name
	T.RequiresHandle = Handle
	if Handle then
		local H = Instance.new("Part")
		H.Name = "Handle"
		H.Size = V(1, 1, 4)
		H.Anchored = true
		H.Position = V(-60, 5, -60)
		H.Parent = T
	end
	WatchTool(T)
	return T
end
local Cases = {
	"character in ReplicatedStorage, EquipTool",
	"character in ReplicatedStorage, no handle",
	"character in ReplicatedStorage, Parent write",
	"character in a Folder in the Workspace",
	"character in ServerStorage",
	"character in nil",
	"equipped, character to ReplicatedStorage and back",
	"equipped, character to nil and back",
	"NPC in ReplicatedStorage",
	"NPC in ServerStorage",
	"NPC in nil",
	"NPC in a Folder in the Workspace",
	"NPC in the Workspace",
	"NPC in the Workspace, a new tool",
	"NPC in a Folder, a new tool",
	"NPC in ReplicatedStorage, a new tool",
	"equipped, character to ServerStorage and back",
	"equipped, character to nil, ReplicatedStorage, back",
	"character in nil, Parent write",
	"NPC in nil, its UnequipTools",
	"NPC in the Workspace, its EquipTool",
	"NPC in nil holding a tool, into the Workspace",
	"NPC in ReplicatedStorage holding a tool, into the Workspace",
	"NPC in nil holding a tool, into ReplicatedStorage",
	"character in ReplicatedStorage holding a tool, back",
	"equipped NPC to nil and back",
	"NPC in the Workspace, a tool with a handle",
	"NPC in the Workspace, a new tool with a handle",
}
local Steps = {
	["character in ReplicatedStorage, EquipTool"] = { move = "ReplicatedStorage", handle = true, steps = { "equip", "unequip" } },
	["character in ReplicatedStorage, no handle"] = { move = "ReplicatedStorage", handle = false, steps = { "equip", "unequip" } },
	["character in ReplicatedStorage, Parent write"] = { move = "ReplicatedStorage", handle = true, steps = { "parent in", "parent out" } },
	["character in a Folder in the Workspace"] = { move = "Folder", handle = true, steps = { "equip", "unequip" } },
	["character in ServerStorage"] = { move = "ServerStorage", handle = true, steps = { "equip", "unequip" } },
	["character in nil"] = { move = "nil", handle = true, steps = { "equip", "unequip" } },
	["equipped, character to ReplicatedStorage and back"] = { handle = true, steps = { "equip", "away ReplicatedStorage", "back", "unequip" } },
	["equipped, character to nil and back"] = { handle = true, steps = { "equip", "away nil", "back", "unequip" } },
	["NPC in ReplicatedStorage"] = { npc = "ReplicatedStorage", steps = { "parent in", "parent out" } },
	["NPC in ServerStorage"] = { npc = "ServerStorage", steps = { "parent in", "parent out" } },
	["NPC in nil"] = { npc = "nil", steps = { "parent in", "parent out" } },
	["NPC in a Folder in the Workspace"] = { npc = "Folder", steps = { "parent in", "parent out" } },
	["NPC in the Workspace"] = { npc = "Workspace", steps = { "parent in", "parent out" } },
	["NPC in the Workspace, a new tool"] = { npc = "Workspace", new = true, steps = { "parent in", "parent out" } },
	["NPC in a Folder, a new tool"] = { npc = "Folder", new = true, steps = { "parent in", "parent out" } },
	["NPC in ReplicatedStorage, a new tool"] = { npc = "ReplicatedStorage", new = true, steps = { "parent in", "parent out" } },
	["equipped, character to ServerStorage and back"] = { handle = true, steps = { "equip", "away ServerStorage", "back", "unequip" } },
	["equipped, character to nil, ReplicatedStorage, back"] = { handle = true, steps = { "equip", "away nil", "away ReplicatedStorage", "back", "unequip" } },
	["character in nil, Parent write"] = { move = "nil", handle = true, steps = { "parent in", "parent out" } },
	["NPC in nil, its UnequipTools"] = { npc = "nil", steps = { "parent in", "npc unequip" } },
	["NPC in the Workspace, its EquipTool"] = { npc = "Workspace", steps = { "npc equip", "npc unequip" } },
	["NPC in nil holding a tool, into the Workspace"] = { npc = "nil", steps = { "parent in", "npc to Workspace", "parent out" } },
	["NPC in ReplicatedStorage holding a tool, into the Workspace"] = { npc = "ReplicatedStorage", steps = { "parent in", "npc to Workspace", "parent out" } },
	["NPC in nil holding a tool, into ReplicatedStorage"] = { npc = "nil", steps = { "parent in", "npc to ReplicatedStorage", "npc to Workspace", "parent out" } },
	["character in ReplicatedStorage holding a tool, back"] = { move = "ReplicatedStorage", handle = true, steps = { "equip", "back", "unequip" } },
	["equipped NPC to nil and back"] = { npc = "Workspace", steps = { "parent in", "npc to nil", "npc to Workspace", "parent out" } },
	["NPC in the Workspace, a tool with a handle"] = { npc = "Workspace", handle = true, steps = { "parent in", "parent out" } },
	["NPC in the Workspace, a new tool with a handle"] = { npc = "Workspace", handle = true, new = true, steps = { "parent in", "parent out" } },
}
--- server
local ServerStorage = game:GetService("ServerStorage")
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
local Folder = Instance.new("Folder")
Folder.Name = "Folder"
Folder.Parent = workspace
local Starter = Rig("StarterCharacter")
for _, Part in Starter:GetChildren() do
	if Part:IsA("BasePart") then
		Part.Anchored = false
	end
end
Starter.Parent = game:GetService("StarterPlayer")
Me.CanLoadCharacterAppearance = false
Me:LoadCharacter()
local C = Me.Character
C.HumanoidRootPart.Anchored = true
local Pack = Me:FindFirstChildOfClass("Backpack")
local function Humanoid()
	return C:FindFirstChildOfClass("Humanoid")
end
local Places = { ReplicatedStorage = Storage, ServerStorage = ServerStorage, Folder = Folder, Workspace = workspace }
P.meet("loaded")
for Index, Label in Cases do
	local Spec = Steps[Label]
	local T
	if not Spec.new then
		T = NewTool("T" .. Index, Spec.handle == true)
		T.Parent = if Spec.npc then Storage else Pack
	end
	local Holder = C
	if Spec.npc then
		Holder = Rig("Npc" .. Index)
		Holder.Parent = Places[Spec.npc]
	elseif Spec.move then
		C.Parent = Places[Spec.move]
	end
	task.wait(0.2)
	P.meet(Label)
	for _, Step in Spec.steps do
		P.meet(Label .. " " .. Step)
		table.clear(Order)
		if Step == "equip" then
			Humanoid():EquipTool(T)
		elseif Step == "unequip" then
			Humanoid():UnequipTools()
		elseif Step == "parent in" then
			if Spec.new then
				T = NewTool("T" .. Index, Spec.handle == true)
			end
			T.Parent = Holder
		elseif Step == "npc to Workspace" then
			Holder.Parent = workspace
		elseif Step == "npc to ReplicatedStorage" then
			Holder.Parent = Storage
		elseif Step == "npc to nil" then
			Holder.Parent = nil
		elseif Step == "npc equip" then
			Holder:FindFirstChildOfClass("Humanoid"):EquipTool(T)
		elseif Step == "npc unequip" then
			Holder:FindFirstChildOfClass("Humanoid"):UnequipTools()
		elseif Step == "away ServerStorage" then
			C.Parent = ServerStorage
		elseif Step == "parent out" then
			T.Parent = if Spec.npc then Storage else Pack
		elseif Step == "away ReplicatedStorage" then
			C.Parent = Storage
		elseif Step == "away nil" then
			C.Parent = nil
		elseif Step == "back" then
			C.Parent = workspace
		end
		task.wait(0.25)
		Flush(Label .. " " .. Step)
		print(Label .. " " .. Step .. " grip: " .. Grips(Holder) .. ", tool in " .. (if T then Where(T) else "none"))
		P.meet(Label .. " " .. Step .. " done")
	end
	C.Parent = workspace
	if Holder ~= C then
		Holder:Destroy()
	end
	if T then
		T:Destroy()
	end
	task.wait(0.2)
	P.meet(Label .. " end")
end
P.meet("server end")
--- client
Me = P.player()
P.meet("loaded")
local function Find(Name)
	for _, Holder in { workspace, Storage, Me:FindFirstChildOfClass("Backpack") } do
		local X = Holder:FindFirstChild(Name, true)
		if X then
			return X
		end
	end
	return nil
end
local Current, CurrentTool
for _, Root in { workspace, Storage } do
	Root.DescendantAdded:Connect(function(X)
		if Current and X:IsA("Tool") and X.Name == "T" .. Current and CurrentTool == nil then
			CurrentTool = X
			WatchTool(X)
		end
	end)
end
for Index, Label in Cases do
	P.meet(Label)
	Current = Index
	CurrentTool = nil
	local T = Find("T" .. Index)
	if T then
		WatchTool(T)
	end
	local C = Me.Character
	local Npc = Find("Npc" .. Index)
	if Npc then
		Npc.ChildAdded:Connect(function(X)
			if X:IsA("Tool") then
				WatchTool(X)
				if T == nil then
					T = X
				end
			end
		end)
	end
	table.clear(Order)
	for _, Step in Steps[Label].steps do
		table.clear(Order)
		P.meet(Label .. " " .. Step)
		task.wait(0.25)
		if T == nil and CurrentTool then
			T = CurrentTool
		end
		if T == nil then
			T = Find("T" .. Index)
			if T then
				WatchTool(T)
				Note("(found " .. T.Name .. " in " .. Where(T) .. ")")
			end
		end
		Flush(Label .. " " .. Step)
		local Holder = Npc or C
		print(Label .. " " .. Step .. " grip: " .. (if Holder then Grips(Holder) else "no model") .. ", tool in " .. (if T then Where(T) else "none"))
		P.meet(Label .. " " .. Step .. " done")
	end
	P.meet(Label .. " end")
end
P.meet("server end")
-- the client's own models
local Camera = workspace.CurrentCamera
local Own = {
	{ "own NPC in nil", nil },
	{ "own NPC in ReplicatedStorage", Storage },
	{ "own NPC in the Camera", Camera },
	{ "own NPC in the Workspace", workspace },
}
for Index, Entry in Own do
	local M = Rig("Own" .. Index)
	M.Parent = Entry[2]
	for _, Handle in { true, false } do
		local T = NewTool(if Handle then "H" .. Index else "N" .. Index, Handle)
		T.Parent = Storage
		task.wait()
		table.clear(Order)
		T.Parent = M
		task.wait(0.1)
		Note(Grips(M))
		T.Parent = Storage
		task.wait(0.1)
		Flush(Entry[1] .. (if Handle then " with a handle" else " no handle"))
		T:Destroy()
	end
	M:Destroy()
end
