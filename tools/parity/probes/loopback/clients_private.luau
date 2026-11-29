-- parity: loopback clients=2
-- What each of two real clients sees of the other's player (src/loopback/replicate.rs, a session of several clients): each
-- player's children and what the server put in its PlayerGui, Backpack and StarterGear; a character each (a Model the server
-- made in the Workspace); a value the server moves from ReplicatedStorage into player 1's PlayerGui, writes there and moves
-- back (what client 2's copy goes through: its events, its Parent, whether the copy that comes back is the same instance and
-- what it holds then), beside one it moves to ServerStorage and back the same way; a folder made in player 1's PlayerGui then
-- moved to ReplicatedStorage; writes inside player 1's PlayerGui and Backpack.
local Storage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local function Children(Instance_)
	local Names = {}
	for _, Child in Instance_:GetChildren() do
		table.insert(Names, Child.ClassName .. ":" .. Child.Name)
	end
	table.sort(Names)
	return table.concat(Names, " ")
end
local function View(Label, Player)
	local Parts = { Label .. " children {" .. Children(Player) .. "}" }
	for _, Name in { "PlayerGui", "Backpack", "StarterGear", "PlayerScripts" } do
		local Container = Player:FindFirstChild(Name)
		if Container then
			table.insert(Parts, Name .. "={" .. Children(Container) .. "}")
		end
	end
	local Character = Player.Character
	table.insert(Parts, "Character=" .. (if Character then Character.Name .. "@" .. tostring(Character.Parent and Character.Parent.Name) else "nil"))
	return table.concat(Parts, " ")
end
local function Value(Name)
	local Made = Instance.new("StringValue")
	Made.Name = Name
	Made.Value = "start"
	Made:SetAttribute("Step", 0)
	Made.Parent = Storage
	return Made
end
--- server
Players.CharacterAutoLoads = false
local All = P.players()
for Index, Player in All do
	for _, Name in { "PlayerGui", "Backpack", "StarterGear" } do
		local Container = Player:WaitForChild(Name, 10)
		local Marker = Instance.new("Folder")
		Marker.Name = "Marker" .. Index
		Marker:SetAttribute("Owner", Index)
		Marker.Parent = Container
	end
	local Body = Instance.new("Model")
	Body.Name = "Body" .. Index
	local Part = Instance.new("Part")
	Part.Anchored = true
	Part.Position = Vector3.new(Index * 10, 50, 0)
	Part.Parent = Body
	Body.Parent = workspace
	Player.Character = Body
end
local Roamer = Value("Roamer")
local Hider = Value("Hider")
for Index, Player in All do
	print(View("player" .. Index, Player))
end
P.meet("ready")
P.meet("viewed")
-- into player 1's PlayerGui (and the other to ServerStorage), written there, then back
Roamer.Parent = All[1].PlayerGui
Hider.Parent = game:GetService("ServerStorage")
P.meet("moved")
P.meet("moved seen")
for _, Item in { Roamer, Hider } do
	Item:SetAttribute("Step", 1)
	Item.Value = "written"
end
All[1].PlayerGui.Marker1:SetAttribute("Written", true)
All[1].Backpack.Marker1:SetAttribute("Written", true)
P.meet("written")
P.meet("written seen")
Roamer.Parent = Storage
Hider.Parent = Storage
P.meet("back")
P.meet("back seen")
-- made in player 1's PlayerGui, then moved out
local Made = Instance.new("Folder")
Made.Name = "Made"
Made:SetAttribute("Born", "gui")
Made.Parent = All[1].PlayerGui
P.meet("made")
P.meet("made seen")
Made.Parent = Storage
P.meet("out")
P.meet("out seen")
--- client
local Mine = P.player()
local All = P.players()
local function Settle()
	for _ = 1, 20 do
		task.wait()
	end
end
Storage:WaitForChild("Roamer", 30)
Storage:WaitForChild("Hider", 30)
P.meet("ready")
Settle()
for Index, Player in All do
	print(View("player" .. Index, Player))
end
local Held = {}
local Log = {}
for _, Name in { "Roamer", "Hider" } do
	local Item = Storage:FindFirstChild(Name)
	Held[Name] = Item
	Item:SetAttribute("Seen", P.client)
	Log[Name] = {}
	Item.AncestryChanged:Connect(function(_, Parent)
		table.insert(Log[Name], "ancestry " .. (if Parent then Parent.Name else "nil"))
	end)
	Item.Destroying:Connect(function()
		table.insert(Log[Name], "destroying")
	end)
	Item:GetAttributeChangedSignal("Step"):Connect(function()
		table.insert(Log[Name], "step " .. tostring(Item:GetAttribute("Step")))
	end)
	Item:GetAttributeChangedSignal("Seen"):Connect(function()
		table.insert(Log[Name], "seen " .. tostring(Item:GetAttribute("Seen")))
	end)
	Item.Changed:Connect(function(Value)
		table.insert(Log[Name], "value " .. tostring(Value))
	end)
end
local function Report(Stage)
	for _, Name in { "Roamer", "Hider" } do
		local Item = Held[Name]
		print(Stage .. " " .. Name .. ": parent " .. tostring(Item.Parent and Item.Parent.Name) .. " value " .. Item.Value .. " step " .. tostring(Item:GetAttribute("Step"))
			.. " seen " .. tostring(Item:GetAttribute("Seen")) .. " log " .. table.concat(Log[Name], ","))
		table.clear(Log[Name])
	end
end
P.meet("viewed")
P.meet("moved")
Settle()
Report("moved")
P.meet("moved seen")
P.meet("written")
Settle()
Report("written")
local Marker = Mine.PlayerGui:FindFirstChild("Marker" .. P.client)
local Pack = All[1].Backpack:FindFirstChild("Marker1")
print("written: my gui marker " .. tostring(Marker and Marker:GetAttribute("Written")) .. " player1 backpack marker " .. tostring(Pack and Pack:GetAttribute("Written")))
P.meet("written seen")
P.meet("back")
Settle()
Report("back")
for _, Name in { "Roamer", "Hider" } do
	local Found = Storage:FindFirstChild(Name)
	print("back " .. Name .. ": found " .. tostring(Found ~= nil) .. " same " .. tostring(Found == Held[Name]))
end
P.meet("back seen")
local Added = {}
Storage.ChildAdded:Connect(function(Child)
	table.insert(Added, Child.Name .. ":" .. tostring(Child:GetAttribute("Born")))
end)
P.meet("made")
Settle()
local Before = Mine.PlayerGui:FindFirstChild("Made")
print("made: in my gui " .. tostring(Before ~= nil))
P.meet("made seen")
P.meet("out")
Settle()
local Out = Storage:FindFirstChild("Made")
print("out: found " .. tostring(Out ~= nil) .. " same " .. tostring(Before ~= nil and Out == Before) .. " added " .. table.concat(Added, ",")
	.. " before parent " .. tostring(Before and Before.Parent and Before.Parent.Name))
P.meet("out seen")
