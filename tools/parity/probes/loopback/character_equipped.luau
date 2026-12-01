-- parity: loopback place=studio
-- Equipped heard by a handler connected after the equip (src/services/tools.rs "Equipped"): on each side, an existing or a new tool,
-- connected while it is equipped or after it left, a second handler beside one connected before, Once and Wait, a model that is
-- no character; the server's grips of a tool equipped for one frame (the client's grip arrives after it left and stays), then
-- another tool from the Backpack and one from the Workspace. Frames are Heartbeats, the server's from its call, a client's from
-- the first event it notes in the step; 2 and more read "later".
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
local function Grips(M)
	local Lines = {}
	for _, X in M:GetDescendants() do
		if X.Name == "RightGrip" then
			table.insert(Lines, X.Parent.Name .. ">" .. tostring(X.Part1 and X.Part1.Parent) .. " " .. Zero(select(12, X.C0:GetComponents())))
		end
	end
	return if #Lines == 0 then "no grip" else table.concat(Lines, "; ")
end
local Current
RunService.Heartbeat:Connect(function()
	Frame += 1
end)
local function Listen(T, Tag, How)
	if How == "Wait" then
		task.spawn(function()
			T.Equipped:Wait()
			NoteAt(T.Name .. " Equipped" .. Tag .. " in " .. Where(T))
		end)
		return
	end
	T.Equipped[How or "Connect"](T.Equipped, function()
		NoteAt(T.Name .. " Equipped" .. Tag .. " in " .. Where(T))
	end)
end
local function Later(Frames, Call)
	task.spawn(function()
		for _ = 1, Frames do
			RunService.Heartbeat:Wait()
		end
		Call()
	end)
end
-- what the client does when a tool comes into the watched model: {label, {frames, tag}...}
local Plans = {}
local function Planned(M)
	M.ChildAdded:Connect(function(X)
		if X:IsA("Tool") and M ~= Current then
			NoteAt(M.Name .. " ChildAdded " .. X.Name)
			for _, Step in Plans[X.Name] or {} do
				Later(Step[1], function()
					NoteAt(X.Name .. " listens" .. Step[2])
					Listen(X, Step[2], Step[3])
				end)
			end
		end
	end)
end
local function Watch(M)
	Current = M
	M.ChildAdded:Connect(function(X)
		if X:IsA("Tool") then
			NoteAt("ChildAdded " .. X.Name)
			X.Unequipped:Connect(function()
				NoteAt(X.Name .. " Unequipped in " .. Where(X))
			end)
			for _, Step in Plans[X.Name] or {} do
				Later(Step[1], function()
					NoteAt(X.Name .. " listens" .. Step[2])
					Listen(X, Step[2], Step[3])
				end)
			end
		end
	end)
	M.ChildRemoved:Connect(function(X)
		if X:IsA("Tool") then
			NoteAt("ChildRemoved " .. X.Name)
		end
	end)
end
local Cases = {
	-- the client's existing tool A (no Equipped listener), equipped by the server: listens 3 frames on
	{ "existing, heard 3 frames on", "A", { { 3, "" } } },
	-- existing B, equipped for a frame, the client listens 6 frames on
	{ "existing, gone, heard 6 frames on", "B", { { 6, "" } } },
	-- the server's existing E (no Equipped listener): the server listens 3 frames after its call
	{ "the server listens 3 frames on", "E", {} },
	-- a new tool N1 equipped for a frame, the client listens 6 frames on
	{ "new, gone, heard 6 frames on", "N1", { { 6, "" } } },
	-- a new tool N2: two listeners, 1 and 4 frames on
	{ "new, two listeners", "N2", { { 1, " (1)" }, { 4, " (2)" } } },
	-- existing C, its listener from the start; a second 3 frames on
	{ "existing, a second listener", "C", { { 3, " (2)" } } },
	-- existing F and G: Once 3 frames on, Wait 3 frames on
	{ "existing, Once 3 frames on", "F", { { 3, "", "Once" } } },
	{ "existing, Wait 3 frames on", "G", { { 3, "", "Wait" } } },
	-- a new tool H in a model that is no character, the client listening 3 frames on
	{ "a model's new tool, heard 3 frames on", "H", { { 3, "" } } },
	-- the stale grip, then D from the Backpack, then the Workspace's W
	{ "stale grip", "S", {} },
	{ "D after the stale grip", "D", { { 0, "" } } },
	{ "W after the stale grip", "W", { { 0, "" } } },
}
--- server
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
local Npc = Rig("Npc")
Npc:PivotTo(CFrame.new(20, 0, 0))
Npc.Parent = workspace
Me.CanLoadCharacterAppearance = false
Me:LoadCharacter()
local C = Me.Character
local Humanoid = C:FindFirstChildOfClass("Humanoid")
Watch(C)
local Pack = Me:FindFirstChildOfClass("Backpack")
local function Tool(Name, Parent)
	local T = Instance.new("Tool")
	T.Name = Name
	local H = Instance.new("Part")
	H.Name = "Handle"
	H.Size = V(1, 1, 4)
	H.Position = V(10, 5, 10)
	H.Parent = T
	T.Grip = CFrame.new(0, 0, -1.5)
	T.Parent = Parent
	return T
end
local Tools = {}
for _, Name in { "A", "B", "C", "E", "F", "G", "S", "D" } do
	Tools[Name] = Tool(Name, Pack)
end
-- (the server's own listeners: A's at once, E's 3 frames after its equip, the new N1 none, N2 3 frames after)
Listen(Tools.A, "")
local function EquipFor(T, Frames)
	Humanoid:EquipTool(T)
	if Frames then
		for _ = 1, Frames do
			RunService.Heartbeat:Wait()
		end
		Humanoid:UnequipTools()
	end
end
local Actions = {
	["existing, heard 3 frames on"] = function() EquipFor(Tools.A) end,
	["existing, gone, heard 6 frames on"] = function() EquipFor(Tools.B, 1) end,
	["the server listens 3 frames on"] = function()
		Later(3, function()
			NoteAt("E listens")
			Listen(Tools.E, "")
		end)
		EquipFor(Tools.E)
	end,
	["new, gone, heard 6 frames on"] = function() EquipFor(Tool("N1", Pack), 1) end,
	["new, two listeners"] = function()
		local T = Tool("N2", Pack)
		Later(3, function()
			NoteAt("N2 listens")
			Listen(T, "")
		end)
		EquipFor(T)
	end,
	["existing, a second listener"] = function() EquipFor(Tools.C) end,
	["existing, Once 3 frames on"] = function() EquipFor(Tools.F) end,
	["existing, Wait 3 frames on"] = function() EquipFor(Tools.G) end,
	["a model's new tool, heard 3 frames on"] = function() Tool("H", workspace.Npc) end,
	["stale grip"] = function() EquipFor(Tools.S, 1) end,
	["D after the stale grip"] = function() EquipFor(Tools.D) end,
	["W after the stale grip"] = function() EquipFor(Tools.W) end,
}
P.meet("loaded")
for _, Case in Cases do
	local Label = Case[1]
	if Label == "W after the stale grip" then
		Tools.W = Tool("W", workspace)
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
	print(Label .. " grips: " .. Grips(C))
	P.meet(Label .. " held")
	P.meet(Label .. " out")
	if Label == "a model's new tool, heard 3 frames on" then
		Base = Frame
		workspace.Npc.H.Parent = nil
		NoteAt("called")
		for _ = 1, 10 do
			RunService.Heartbeat:Wait()
		end
		Flush(Label .. " out")
	elseif Label ~= "stale grip" and Label ~= "D after the stale grip" then
		Base = Frame
		Humanoid:UnequipTools()
		NoteAt("called")
		for _ = 1, 10 do
			RunService.Heartbeat:Wait()
		end
		Flush(Label .. " out")
	end
	P.meet(Label .. " done")
	print(Label .. " grips after: " .. Grips(C))
end
P.meet("end")
--- client
local Me = P.player()
P.meet("loaded")
local Deadline = os.clock() + 10
while not (Me.Character and Me.Character:FindFirstChild("Right Arm")) and os.clock() < Deadline do
	task.wait()
end
local C = Me.Character
Watch(C)
Planned(workspace:WaitForChild("Npc", 5))
local Pack = Me:FindFirstChildOfClass("Backpack")
Listen(Pack:WaitForChild("C", 5), " (1)")
for _, Case in Cases do
	local Label = Case[1]
	Plans = { [Case[2]] = Case[3] }
	table.clear(Order)
	Base = nil
	P.meet(Label)
	P.meet(Label .. " held")
	Flush(Label .. " in")
	print(Label .. " grips: " .. Grips(C))
	P.meet(Label .. " out")
	P.meet(Label .. " done")
	if Label ~= "stale grip" and Label ~= "D after the stale grip" then
		Flush(Label .. " out")
	end
	print(Label .. " grips after: " .. Grips(C))
end
P.meet("end")
