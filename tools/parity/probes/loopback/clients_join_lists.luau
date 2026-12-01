-- parity: loopback clients=4
-- The order each of four real clients, joined one after another, lists what came into a list before it joined (src/loopback/
-- replicate.rs join, a session of several clients): Players, a list made before any join, a long list the server reordered
-- before any join, a list the server adds three items to as each player comes in and one more two seconds on, and a list of
-- folders (one a player, each holding three) with what is in each.
local Storage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local function Names(Parent)
	local Out = {}
	for _, Child in Parent:GetChildren() do
		table.insert(Out, if Child:IsA("Player") then tostring(Child.UserId) else Child.Name)
	end
	return table.concat(Out, ",")
end
local function Show()
	print("players " .. Names(Players))
	for _, Name in { "Before", "Long", "Joins" } do
		print(string.lower(Name) .. " " .. Names(Storage:WaitForChild(Name)))
	end
	local Nest = Storage:WaitForChild("Nest")
	local Parts = { "nest " .. Names(Nest) }
	for _, Child in Nest:GetChildren() do
		table.insert(Parts, Child.Name .. ":" .. Names(Child))
	end
	print(table.concat(Parts, " "))
end
--- server
Players.CharacterAutoLoads = false
local function Make(Name, Parent)
	local Made = Instance.new("Folder")
	Made.Name = Name
	Made.Parent = Parent
	return Made
end
local Before = Make("Before", Storage)
for Index = 1, 6 do
	Make("B" .. Index, Before)
end
-- (out of a list of more than 20 the last child takes a taken one's place: the server's list is L1,L22,L3,...,L21,L2)
local Long = Make("Long", Storage)
for Index = 1, 22 do
	Make("L" .. Index, Long)
end
local Second = Long:FindFirstChild("L2")
Second.Parent = nil
Second.Parent = Long
local Joins = Make("Joins", Storage)
local Nest = Make("Nest", Storage)
local Late = 0
Players.PlayerAdded:Connect(function(Player)
	local Id = Player.UserId
	for _, Suffix in { "a", "b", "c" } do
		Make("J" .. Id .. Suffix, Joins)
	end
	local Inner = Instance.new("Folder")
	Inner.Name = "N" .. Id
	for Index = 1, 3 do
		Make("n" .. Index, Inner)
	end
	Inner.Parent = Nest
	task.delay(2, function()
		Make("K" .. Id, Joins)
		Late += 1
	end)
end)
P.players()
while Late < P.clients do
	task.wait()
end
Show()
P.meet("ready")
P.meet("shown")
--- client
P.players()
P.meet("ready")
Show()
P.meet("shown")
