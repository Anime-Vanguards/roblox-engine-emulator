-- parity: loopback clients=2
-- Writes and moves in one server frame across player 1's PlayerGui, as each of two real clients sees them (src/loopback/
-- replicate.rs route, a session of several clients): a folder client 2 had seen, now in that PlayerGui, whose value is written
-- and which then leaves it (A), or which leaves it and then is written (C); one in view written and then moved in (B), or moved
-- in and then written (D); one only ever in that PlayerGui, written and then moved out (E). Each client logs the events of its
-- copies (the value's Changed, the folder's AttributeChanged, both's AncestryChanged) and their values after each step.
local Storage = game:GetService("ReplicatedStorage")
local Names = { "A", "B", "C", "D", "E" }
--- server
game:GetService("Players").CharacterAutoLoads = false
local function Item(Name, Parent)
	local Folder = Instance.new("Folder")
	Folder.Name = Name
	Folder:SetAttribute("W", "start")
	local Value = Instance.new("StringValue")
	Value.Name = "Leaf"
	Value.Value = "start"
	Value.Parent = Folder
	Folder.Parent = Parent
	return Folder
end
local All = P.players()
local Gui = All[1]:WaitForChild("PlayerGui")
local Items = {}
for _, Name in { "A", "B", "C", "D" } do
	Items[Name] = Item(Name, Storage)
end
P.meet("ready")
P.meet("ready seen")
Items.A.Parent = Gui
Items.C.Parent = Gui
Items.E = Item("E", Gui)
P.meet("hidden")
P.meet("hidden seen")
-- (one frame: no yield between these)
Items.A.Leaf.Value = "a"
Items.A:SetAttribute("W", "a")
Items.A.Parent = Storage
Items.B.Leaf.Value = "b"
Items.B:SetAttribute("W", "b")
Items.B.Parent = Gui
Items.C.Parent = Storage
Items.C.Leaf.Value = "c"
Items.C:SetAttribute("W", "c")
Items.D.Parent = Gui
Items.D.Leaf.Value = "d"
Items.D:SetAttribute("W", "d")
Items.E.Leaf.Value = "e"
Items.E:SetAttribute("W", "e")
Items.E.Parent = Storage
P.meet("same")
P.meet("same seen")
Items.B.Parent = Storage
Items.D.Parent = Storage
P.meet("back")
P.meet("back seen")
--- client
local Held, Log = {}, {}
local function Watch(Folder)
	local Name = Folder.Name
	Held[Name] = Folder
	Log[Name] = Log[Name] or {}
	local Leaf = Folder:WaitForChild("Leaf", 10)
	Leaf.Changed:Connect(function(Value)
		table.insert(Log[Name], "value " .. tostring(Value))
	end)
	Folder:GetAttributeChangedSignal("W"):Connect(function()
		table.insert(Log[Name], "attr " .. tostring(Folder:GetAttribute("W")))
	end)
	Folder.AncestryChanged:Connect(function(Child, Parent)
		table.insert(Log[Name], "ancestry " .. Child.Name .. ">" .. tostring(Parent and Parent.Name))
	end)
end
local function Settle()
	for _ = 1, 20 do
		task.wait()
	end
end
local function Report(Stage)
	for _, Name in Names do
		local Folder = Held[Name]
		if Folder then
			local Leaf = Folder:FindFirstChild("Leaf")
			print(Stage .. " " .. Name .. ": parent " .. tostring(Folder.Parent and Folder.Parent.Name) .. " value " .. tostring(Leaf and Leaf.Value)
				.. " attr " .. tostring(Folder:GetAttribute("W")) .. " log " .. table.concat(Log[Name], ","))
			table.clear(Log[Name])
		else
			print(Stage .. " " .. Name .. ": none")
		end
	end
end
for _, Name in { "A", "B", "C", "D" } do
	Watch(Storage:WaitForChild(Name, 30))
end
-- (E, which only player 1 sees at first: watched where it arrives)
local function Arrived(Child)
	if Child.Name == "E" and not Held.E then
		local Leaf = Child:FindFirstChild("Leaf")
		local Seen = "arrived " .. tostring(Child.Parent and Child.Parent.Name) .. " value " .. tostring(Leaf and Leaf.Value) .. " attr " .. tostring(Child:GetAttribute("W"))
		Watch(Child)
		table.insert(Log.E, 1, Seen)
	end
end
Storage.ChildAdded:Connect(Arrived)
P.player():WaitForChild("PlayerGui").ChildAdded:Connect(Arrived)
P.meet("ready")
P.meet("ready seen")
P.meet("hidden")
Settle()
Report("hidden")
P.meet("hidden seen")
P.meet("same")
Settle()
Report("same")
P.meet("same seen")
P.meet("back")
Settle()
Report("back")
P.meet("back seen")
