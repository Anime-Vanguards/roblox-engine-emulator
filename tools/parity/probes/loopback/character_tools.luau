-- parity: loopback place=studio
-- Tools (src/services/tools.rs): a player's character (a StarterCharacter of the probe's own: an R6 rig whose Torso holds its Right
-- Shoulder, the Right Arm a RightGripAttachment) equipping and unequipping tools by Humanoid:EquipTool / UnequipTools and by Parent
-- writes, the Tool's events on both sides in their order, the RightGrip; models with a Humanoid that are no character, which can
-- and cannot hold a tool with a handle; Tool:Activate heard on the client.
local Players = game:GetService("Players")
local Order = {}
local function Note(Text)
	table.insert(Order, Text)
end
local function Flush(Label)
	print(Label .. ": " .. table.concat(Order, ", "))
	table.clear(Order)
end
local function Where(X)
	return if X.Parent then X.Parent.ClassName else "nil"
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
	T.Activated:Connect(function()
		Note(T.Name .. " Activated")
	end)
	T.Deactivated:Connect(function()
		Note(T.Name .. " Deactivated")
	end)
	T.AncestryChanged:Connect(function(Child)
		if Child == T then
			Note(T.Name .. " AncestryChanged " .. Where(T))
		end
	end)
end
local function Grip(C)
	local Lines = {}
	for _, X in C:GetDescendants() do
		if X.Name == "RightGrip" then
			table.insert(Lines, X.ClassName .. " in " .. X.Parent.Name .. " " .. tostring(X.Part0) .. ">" .. tostring(X.Part1) .. " C0 " .. P.nums(X.C0:GetComponents()) .. " C1 " .. P.nums(X.C1:GetComponents()))
		end
	end
	return if #Lines == 0 then "no grip" else table.concat(Lines, "; ")
end
local function Watch(C)
	C.ChildAdded:Connect(function(X)
		if X:IsA("Tool") then
			Note("character ChildAdded " .. X.Name)
		end
	end)
	C.ChildRemoved:Connect(function(X)
		if X:IsA("Tool") then
			Note("character ChildRemoved " .. X.Name)
		end
	end)
	C.DescendantRemoving:Connect(function(X)
		if X.Name == "RightGrip" then
			Note("grip removing")
		end
	end)
end
local function Tools(X)
	local Names = {}
	for _, K in X:GetChildren() do
		if K:IsA("Tool") then
			table.insert(Names, K.Name)
		end
	end
	return "[" .. table.concat(Names, " ") .. "]"
end
local Labels = { "equip T1", "equip T2 over T1", "unequip", "unequip with none", "equip T3, no handle", "unequip T3", "equip T1 again", "equip T1 while equipped", "activate T1", "deactivate T1", "T1 to the Backpack by Parent", "T2 into the character by Parent", "T1 in as well", "unequip both", "T1 into the Workspace", "equip T1 from the Workspace", "unequip it", "equip a Part", "equip nil", "equip a tool of no parent", "unequip that" }
--- server
local Me = P.player()
local Deadline = os.clock() + 30
while (Me.Character == nil or not Me:HasAppearanceLoaded()) and os.clock() < Deadline do
	task.wait()
end
task.wait(0.2)
local V = Vector3.new
local function Rig(Name, Spec)
	local M = Instance.new("Model")
	M.Name = Name
	local Parts = {}
	for _, Entry in Spec.parts do
		local Q = Instance.new("Part")
		Q.Name = Entry[1]
		Q.Size = Entry[2]
		Q.Position = Entry[3]
		Q.Anchored = Spec.anchored == true
		Q.Parent = M
		Parts[Entry[1]] = Q
	end
	for _, Joint in Spec.joints or {} do
		local W = Instance.new("Motor6D")
		W.Name = Joint[1]
		W.Part0 = Parts[Joint[2]]
		W.Part1 = Parts[Joint[3]]
		W.C0 = Parts[Joint[2]].CFrame:ToObjectSpace(Parts[Joint[3]].CFrame)
		W.Parent = Parts[Joint[2]]
	end
	if Spec.attachment then
		local G = Instance.new("Attachment")
		G.Name = "RightGripAttachment"
		G.CFrame = CFrame.new(0.1, -0.9, 0.2)
		G.Parent = Parts[Spec.attachment]
	end
	local H = Instance.new("Humanoid")
	if Spec.r15 then
		H.RigType = Enum.HumanoidRigType.R15
	end
	H.Parent = M
	if Parts.HumanoidRootPart then
		M.PrimaryPart = Parts.HumanoidRootPart
	end
	return M
end
local HRP = { "HumanoidRootPart", V(2, 2, 1), V(0, 3, 0) }
local TORSO = { "Torso", V(2, 2, 1), V(0, 3, 0) }
local ARM = { "Right Arm", V(1, 2, 1), V(1.5, 3, 0) }
local HAND = { "RightHand", V(1, 1, 1), V(1.5, 2, 0) }
local R6 = { { "RootJoint", "HumanoidRootPart", "Torso" }, { "Right Shoulder", "Torso", "Right Arm" } }
local Starter = Rig("StarterCharacter", { parts = { HRP, TORSO, ARM }, joints = R6, attachment = "Right Arm" })
Starter.Parent = game:GetService("StarterPlayer")
Me.CanLoadCharacterAppearance = false
Me:LoadCharacter()
local C = Me.Character
local Humanoid = C:FindFirstChildOfClass("Humanoid")
Watch(C)
local Pack = Me:FindFirstChildOfClass("Backpack")
local function Tool(Name, Handle, Requires)
	local T = Instance.new("Tool")
	T.Name = Name
	T.RequiresHandle = Requires
	if Handle then
		local H = Instance.new("Part")
		H.Name = "Handle"
		H.Size = V(1, 1, 4)
		H.Parent = T
	end
	T.Grip = CFrame.new(0, 0, -1.5)
	T.Parent = Pack
	WatchTool(T)
	return T
end
local T1 = Tool("T1", true, true)
local T2 = Tool("T2", false, false)
local T3 = Tool("T3", false, true)
print("defaults: CanBeDropped " .. tostring(T1.CanBeDropped) .. ", Enabled " .. tostring(T1.Enabled) .. ", ManualActivationOnly " .. tostring(T1.ManualActivationOnly) .. ", Grip " .. P.nums(Instance.new("Tool").Grip:GetComponents()))
local Loose
local Cases = {
	function() Humanoid:EquipTool(T1) end,
	function() Humanoid:EquipTool(T2) end,
	function() Humanoid:UnequipTools() end,
	function() Humanoid:UnequipTools() end,
	function() Humanoid:EquipTool(T3) end,
	function() Humanoid:UnequipTools() end,
	function() Humanoid:EquipTool(T1) end,
	function() Humanoid:EquipTool(T1) end,
	function() T1:Activate() end,
	function() T1:Deactivate() end,
	function() T1.Parent = Pack end,
	function() T2.Parent = C end,
	function() T1.Parent = C end,
	function() Humanoid:UnequipTools() end,
	function() T1.Parent = workspace end,
	function() Humanoid:EquipTool(T1) end,
	function() Humanoid:UnequipTools() end,
	function() Humanoid:EquipTool(Instance.new("Part")) end,
	function() Humanoid:EquipTool(nil) end,
	function()
		Loose = Instance.new("Tool")
		Loose.Name = "Loose"
		Loose.RequiresHandle = false
		WatchTool(Loose)
		Humanoid:EquipTool(Loose)
	end,
	function() Humanoid:UnequipTools() end,
}
P.meet("tools")
table.clear(Order)
for Index, Call in Cases do
	P.meet("case " .. Index)
	local Result = P.try(Call)
	print(Labels[Index] .. ": " .. Result .. ", Backpack " .. Tools(Pack) .. ", character " .. Tools(C))
	task.wait(0.2)
	Flush(Labels[Index] .. " events")
	print(Labels[Index] .. " after: " .. Grip(C))
	P.meet("case " .. Index .. " done")
end
print("arguments: none " .. P.try(Humanoid.EquipTool, Humanoid) .. ", 5 " .. P.try(Humanoid.EquipTool, Humanoid, 5) .. ", dot " .. P.try(Humanoid.EquipTool, workspace, T1))
-- models that are no character's
local Npcs = {
	{ "a Humanoid alone", { parts = {} } },
	{ "a root", { parts = { HRP } } },
	{ "a root and a Right Arm", { parts = { HRP, ARM } } },
	{ "R6 with its Right Shoulder", { parts = { HRP, TORSO, ARM }, joints = R6 } },
	{ "R6 with its Right Shoulder, no root", { parts = { TORSO, ARM }, joints = { R6[2] } } },
	{ "R15 with a RightHand", { parts = { HRP, HAND }, r15 = true } },
	{ "R15 with a RightHand and its attachment", { parts = { HRP, HAND }, r15 = true, attachment = "RightHand" } },
	{ "R15 with a RightHand, no root", { parts = { HAND }, r15 = true } },
	{ "R6 with a RightHand", { parts = { HRP, HAND } } },
}
for _, Entry in Npcs do
	local M = Rig("Npc", Entry[2])
	M.Parent = workspace
	for _, Handle in { true, false } do
		local T = Instance.new("Tool")
		T.Name = if Handle then "H" else "N"
		T.RequiresHandle = Handle
		if Handle then
			local H = Instance.new("Part")
			H.Name = "Handle"
			H.Parent = T
		end
		WatchTool(T)
		T.Parent = M
		task.wait()
		T:Activate()
		task.wait(0.1)
		Note(T.Name .. " " .. Grip(M))
		T.Parent = nil
		task.wait()
	end
	Flush("model with " .. Entry[1])
	M:Destroy()
end
P.meet("npcs")
-- Activate heard by the client
local T4 = Tool("T4", true, true)
Humanoid:EquipTool(T4)
P.meet("activate")
task.wait(0.2)
T4:Activate()
task.wait(0.2)
P.meet("activated")
Humanoid:UnequipTools()
--- client
local Me = P.player()
P.meet("tools")
local C = Me.Character
Watch(C)
local Pack = Me:FindFirstChildOfClass("Backpack")
for _, T in Pack:GetChildren() do
	WatchTool(T)
end
table.clear(Order)
for Index, Label in Labels do
	P.meet("case " .. Index)
	P.meet("case " .. Index .. " done")
	task.wait(0.1)
	for _, Holder in { C, Pack, workspace } do
		for _, T in Holder:GetChildren() do
			if T:IsA("Tool") then
				WatchTool(T)
			end
		end
	end
	Flush(Label .. " events")
	print(Label .. " after: Backpack " .. Tools(Pack) .. ", character " .. Tools(C) .. ", " .. Grip(C))
end
P.meet("npcs")
P.meet("activate")
local T4 = C:WaitForChild("T4", 5)
if T4 then
	WatchTool(T4)
end
table.clear(Order)
P.meet("activated")
task.wait(0.2)
Flush("client hears T4")
