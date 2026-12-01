-- parity: loopback place=studio
-- Tools' grips (src/services/tools.rs "Who makes it", "Its removal"): who makes a tool's RightGrip and when each side has it, by
-- where the tool comes from (the player's Backpack, the Workspace, ReplicatedStorage, ServerStorage, a new instance made in the
-- Backpack or with no parent, one with no handle), on the probe's R6 rig and the default R15; Equipped of a tool that arrives at
-- the client as a new instance, heard by a handler connected in ChildAdded or k frames on; a tool equipped for one frame (the
-- client's grip reaches the server after it left). Frames are Heartbeats, the server's from its call, a client's from the first
-- event of the step it notes; 2 and more read "later" (the client's grip reaches a real server 2 or 3 frames on).
local RunService = game:GetService("RunService")
local Frame = 0
local Order = {}
local function NoteAt(Text)
	table.insert(Order, { Text, Frame })
end
local Base
local function Flush(Label)
	local Parts = {}
	local First = Base or (Order[1] and Order[1][2]) or Frame
	for _, Entry in Order do
		local At = Entry[2] - First
		table.insert(Parts, Entry[1] .. "@" .. (if At >= 2 then "later" else tostring(At)))
	end
	print(Label .. ": " .. table.concat(Parts, ", "))
	table.clear(Order)
end
local function Where(X)
	return if X.Parent then X.Parent.ClassName else "nil"
end
local function Zero(Value)
	if Value == 0 then
		return if 1 / Value < 0 then "-0" else "+0"
	end
	return P.num(Value)
end
local function ArmOf(C)
	return C and (C:FindFirstChild("RightHand") or C:FindFirstChild("Right Arm"))
end
local function GripOf(C)
	local Arm = ArmOf(C)
	local G = Arm and Arm:FindFirstChild("RightGrip")
	if not G then
		return "none"
	end
	return "last " .. Zero(select(12, G.C0:GetComponents())) .. " to " .. tostring(G.Part1 and G.Part1.Parent)
end
local function FullGrip(C)
	local Lines = {}
	for _, X in C:GetDescendants() do
		if X.Name == "RightGrip" then
			table.insert(Lines, X.ClassName .. " in " .. X.Parent.Name .. " " .. tostring(X.Part0) .. ">" .. tostring(X.Part1 and X.Part1.Parent) .. " C0 " .. P.nums(X.C0:GetComponents()) .. " C1 " .. P.nums(X.C1:GetComponents()))
		end
	end
	return if #Lines == 0 then "no grip" else table.concat(Lines, "; ")
end
local Watched = {}
local function WatchTool(T, Delay)
	if Watched[T] then
		return
	end
	Watched[T] = true
	local function Listen()
		T.Equipped:Connect(function(Mouse)
			NoteAt(T.Name .. " Equipped " .. typeof(Mouse) .. " in " .. Where(T))
		end)
	end
	if Delay == nil or Delay < 0 then
		Listen()
	else
		task.spawn(function()
			for _ = 1, Delay do
				RunService.Heartbeat:Wait()
			end
			NoteAt(T.Name .. " listens")
			Listen()
		end)
	end
	T.Unequipped:Connect(function()
		NoteAt(T.Name .. " Unequipped in " .. Where(T))
	end)
	T.AncestryChanged:Connect(function(Child)
		if Child == T then
			NoteAt(T.Name .. " AncestryChanged " .. Where(T))
		end
	end)
end
local Current
local LastGrip = "none"
local Delay = -1
RunService.Heartbeat:Connect(function()
	Frame += 1
	if Current then
		local Now = GripOf(Current)
		if Now ~= LastGrip then
			LastGrip = Now
			NoteAt("grip " .. Now)
		end
	end
end)
local function Watch(C)
	Current = C
	LastGrip = GripOf(C)
	C.ChildAdded:Connect(function(X)
		if X:IsA("Tool") then
			NoteAt("character ChildAdded " .. X.Name)
			WatchTool(X, Delay)
		end
	end)
	C.ChildRemoved:Connect(function(X)
		if X:IsA("Tool") then
			NoteAt("character ChildRemoved " .. X.Name)
		end
	end)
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
end
-- { label, the client's Equipped listener k frames after the arrival (none: in ChildAdded) }
local Cases = {
	{ "backpack" },
	{ "workspace" },
	{ "new in backpack" },
	{ "new, no parent" },
	{ "from ReplicatedStorage" },
	{ "from ServerStorage" },
	{ "new, no handle" },
	{ "new in backpack, heard at once", 0 },
	{ "new in backpack, heard 1 frame on", 1 },
	{ "new in backpack, heard 3 frames on", 3 },
	{ "new in backpack, heard 10 frames on", 10 },
	{ "new, no handle, heard 3 frames on", 3 },
	{ "equipped for a frame" },
	{ "backpack by Parent" },
}
local R15Cases = { { "R15 backpack" }, { "R15 workspace" }, { "R15 new in backpack" } }
--- server
local Players = game:GetService("Players")
local V = Vector3.new
local Me = P.player()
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
local function Rig(Name, Spec)
	local M = Instance.new("Model")
	M.Name = Name
	local Parts = {}
	for _, Entry in Spec.parts do
		local Q = Instance.new("Part")
		Q.Name = Entry[1]
		Q.Size = Entry[2]
		Q.Position = Entry[3]
		Q.Parent = M
		Parts[Entry[1]] = Q
	end
	for _, Joint in Spec.joints do
		local W = Instance.new("Motor6D")
		W.Name = Joint[1]
		W.Part0 = Parts[Joint[2]]
		W.Part1 = Parts[Joint[3]]
		W.C0 = Parts[Joint[2]].CFrame:ToObjectSpace(Parts[Joint[3]].CFrame)
		W.Parent = Parts[Joint[2]]
	end
	local G = Instance.new("Attachment")
	G.Name = "RightGripAttachment"
	G.CFrame = CFrame.new(0.1, -0.9, 0.2)
	G.Parent = Parts["Right Arm"]
	local H = Instance.new("Humanoid")
	H.Parent = M
	M.PrimaryPart = Parts.HumanoidRootPart
	return M
end
local Starter = Rig("StarterCharacter", {
	parts = { { "HumanoidRootPart", V(2, 2, 1), V(0, 3, 0) }, { "Torso", V(2, 2, 1), V(0, 3, 0) }, { "Right Arm", V(1, 2, 1), V(1.5, 3, 0) } },
	joints = { { "RootJoint", "HumanoidRootPart", "Torso" }, { "Right Shoulder", "Torso", "Right Arm" } },
})
Starter.Parent = game:GetService("StarterPlayer")
Me.CanLoadCharacterAppearance = false
Me:LoadCharacter()
local C = Me.Character
Watch(C)
local Pack = Me:FindFirstChildOfClass("Backpack")
local function Tool(Name, Parent, Handle)
	local T = Instance.new("Tool")
	T.Name = Name
	T.RequiresHandle = Handle ~= false
	if Handle ~= false then
		local H = Instance.new("Part")
		H.Name = "Handle"
		H.Size = V(1, 1, 4)
		H.Position = V(10, 5, 10)
		H.Parent = T
	end
	T.Grip = CFrame.new(0, 0, -1.5)
	WatchTool(T)
	T.Parent = Parent
	return T
end
local T1 = Tool("T1", Pack)
local TW = Tool("TW", nil)
local TR = Tool("TR", game:GetService("ReplicatedStorage"))
local TS = Tool("TS", game:GetService("ServerStorage"))
local function Humanoid()
	return C:FindFirstChildOfClass("Humanoid")
end
local Count = 0
local function New(Handle, Parent)
	Count += 1
	return Tool("N" .. Count, Parent, Handle)
end
local Actions = {
	["backpack"] = function() Humanoid():EquipTool(T1) end,
	["workspace"] = function() Humanoid():EquipTool(TW) end,
	["new in backpack"] = function() Humanoid():EquipTool(New(true, Pack)) end,
	["new, no parent"] = function() Humanoid():EquipTool(New(true, nil)) end,
	["from ReplicatedStorage"] = function() Humanoid():EquipTool(TR) end,
	["from ServerStorage"] = function() Humanoid():EquipTool(TS) end,
	["new, no handle"] = function() Humanoid():EquipTool(New(false, nil)) end,
	["new in backpack, heard at once"] = function() Humanoid():EquipTool(New(true, Pack)) end,
	["new in backpack, heard 1 frame on"] = function() Humanoid():EquipTool(New(true, Pack)) end,
	["new in backpack, heard 3 frames on"] = function() Humanoid():EquipTool(New(true, Pack)) end,
	["new in backpack, heard 10 frames on"] = function() Humanoid():EquipTool(New(true, Pack)) end,
	["new, no handle, heard 3 frames on"] = function() Humanoid():EquipTool(New(false, nil)) end,
	["equipped for a frame"] = function()
		Humanoid():EquipTool(T1)
		RunService.Heartbeat:Wait()
		Humanoid():UnequipTools()
	end,
	["backpack by Parent"] = function() T1.Parent = C end,
	["R15 backpack"] = function() Humanoid():EquipTool(T1) end,
	["R15 workspace"] = function() Humanoid():EquipTool(TW) end,
	["R15 new in backpack"] = function() Humanoid():EquipTool(New(true, Pack)) end,
}
-- (a tool put in the Workspace away from the player, its handle the server's: a handle the client owned as it fell reached the
-- client's grip a frame or more late in one take of two)
local function Place(T)
	T.Handle.Position = V(200, 5, 200)
	T.Parent = workspace
	T.Handle:SetNetworkOwner(nil)
end
local Prepare = {
	["workspace"] = function() Place(TW) end,
	["R15 workspace"] = function() Place(TW) end,
}
local function Run(List)
	for _, Case in List do
		local Label = Case[1]
		if Prepare[Label] then
			Prepare[Label]()
		end
		P.meet(Label)
		table.clear(Order)
		Base = Frame
		Actions[Label]()
		NoteAt("called")
		for _ = 1, 15 do
			RunService.Heartbeat:Wait()
		end
		Flush(Label .. " in")
		print(Label .. " grip: " .. FullGrip(C))
		P.meet(Label .. " held")
		P.meet(Label .. " out")
		Base = Frame
		Humanoid():UnequipTools()
		NoteAt("called")
		for _ = 1, 10 do
			RunService.Heartbeat:Wait()
		end
		Flush(Label .. " out")
		P.meet(Label .. " done")
	end
end
P.meet("loaded")
Run(Cases)
P.meet("R6 end")
-- the default R15 rig
Starter:Destroy()
Me:LoadCharacter()
C = Me.Character
Watch(C)
Pack = Me:FindFirstChildOfClass("Backpack")
T1 = Tool("T1", Pack)
TW = Tool("TW", nil)
P.meet("R15 loaded")
Run(R15Cases)
P.meet("end")
--- client
local Me = P.player()
P.meet("loaded")
local function Character(Arm)
	local Deadline = os.clock() + 10
	while not (Me.Character and Me.Character:FindFirstChild(Arm)) and os.clock() < Deadline do
		task.wait()
	end
	return Me.Character
end
local function Run(List, C)
	for _, Case in List do
		local Label = Case[1]
		for _, Holder in { C, Me:FindFirstChildOfClass("Backpack"), workspace, game:GetService("ReplicatedStorage") } do
			for _, T in Holder:GetChildren() do
				if T:IsA("Tool") then
					WatchTool(T)
				end
			end
		end
		Delay = Case[2] or -1
		table.clear(Order)
		Base = nil
		P.meet(Label)
		P.meet(Label .. " held")
		Flush(Label .. " in")
		print(Label .. " grip: " .. FullGrip(C))
		P.meet(Label .. " out")
		P.meet(Label .. " done")
		Flush(Label .. " out")
	end
end
local C = Character("Right Arm")
Watch(C)
Run(Cases, C)
P.meet("R6 end")
P.meet("R15 loaded")
C = Character("RightHand")
Watch(C)
Run(R15Cases, C)
P.meet("end")
