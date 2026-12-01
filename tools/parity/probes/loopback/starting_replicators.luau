-- parity: loopback players=2
-- A server's connections: NetworkServer is empty before a player joins, then holds a ServerReplicator a player, each in before its
-- player's PlayerAdded (what its ChildAdded handler sees of its player: GetPlayer and Players), and Stats.Network an item a
-- player; a client holds its ClientReplicator.
local Players = game:GetService("Players")
local function List(Parent)
	local Names = {}
	for _, Child in Parent:GetChildren() do
		table.insert(Names, Child.ClassName .. ":" .. Child.Name)
	end
	return table.concat(Names, " ")
end
--- server
local NetworkServer = game:GetService("NetworkServer")
local Network = game:GetService("Stats"):FindFirstChild("Network")
print("start {" .. List(NetworkServer) .. "} {" .. List(Network) .. "}")
local Log = {}
NetworkServer.ChildAdded:Connect(function(Child)
	local Got = (Child :: any):GetPlayer()
	table.insert(Log, "added " .. Child.ClassName .. " " .. Child.Name .. " player " .. (if Got then Got.ClassName else "nil") .. " players " .. #Players:GetPlayers())
end)
Players.PlayerAdded:Connect(function(Player)
	local Own = 0
	for _, Child in NetworkServer:GetChildren() do
		if (Child :: any):GetPlayer() == Player then
			Own += 1
		end
	end
	table.insert(Log, "player added " .. Own)
end)
local Player = P.player()
P.meet("joined")
print(Log[1], Log[2])
print("now", #NetworkServer:GetChildren() == #Players:GetPlayers(), #Network:GetChildren() - #Players:GetPlayers())
print("replicator", (NetworkServer:GetChildren()[1] :: any):GetPlayer() == Player, NetworkServer:GetChildren()[1]:GetFullName())
P.meet("seen")
--- client
local NetworkClient = game:GetService("NetworkClient")
print("start {" .. List(NetworkClient) .. "}", (NetworkClient:GetChildren()[1] :: any):GetPlayer() == Players.LocalPlayer, List(game:GetService("Stats"):FindFirstChild("Network")))
print("server's", game:FindFirstChildWhichIsA("ServerReplicator", true))
P.meet("joined")
P.meet("seen")
