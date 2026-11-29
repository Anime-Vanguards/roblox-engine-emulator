-- parity: loopback clients=4
-- The order four real clients list the players in (src/loopback/replicate.rs, a session of several clients, joined one after
-- another): Players' children and GetPlayers on each client and on the server, and a folder's children the server made before
-- and between the joins.
local Storage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local function Ids(List)
	local Out = {}
	for _, Item in List do
		table.insert(Out, if Item:IsA("Player") then tostring(Item.UserId) else Item.Name)
	end
	return table.concat(Out, ",")
end
--- server
Players.CharacterAutoLoads = false
local Folder = Instance.new("Folder")
Folder.Name = "Joins"
Folder.Parent = Storage
Players.PlayerAdded:Connect(function(Player)
	local Mark = Instance.new("Folder")
	Mark.Name = "J" .. Player.UserId
	Mark.Parent = Folder
end)
P.players()
print("players " .. Ids(Players:GetPlayers()) .. " children " .. Ids(Players:GetChildren()))
P.meet("ready")
--- client
P.players()
P.meet("ready")
print("players " .. Ids(Players:GetPlayers()) .. " children " .. Ids(Players:GetChildren()) .. " joins " .. Ids(Storage:WaitForChild("Joins"):GetChildren()))
