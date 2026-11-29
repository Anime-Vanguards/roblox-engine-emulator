-- parity: loopback clients=3
-- Three real clients and their server (src/loopback, a session of several clients): who each client sees in Players; one
-- client fires, the server acts (an attribute everyone sees, an event to one other client with the sender's Player, an event
-- to all), and the clients see it in order; calls each client makes at once that finish out of order (each connection numbers
-- its own calls from the same start); the server's calls to every client at once; events to all and to each, in order.
local Storage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local function Ids(List)
	local Out = {}
	for _, Player in List do
		table.insert(Out, tostring(Player.UserId))
	end
	return table.concat(Out, ",")
end
--- server
Players.CharacterAutoLoads = false
local All = P.players()
print("players " .. Ids(Players:GetPlayers()))
local Relay = Instance.new("RemoteEvent")
Relay.Name = "Relay"
Relay.Parent = Storage
local Ask = Instance.new("RemoteFunction")
Ask.Name = "Ask"
Ask.Parent = Storage
local Board = Instance.new("Folder")
Board.Name = "Board"
Board.Parent = Storage
Relay.OnServerEvent:Connect(function(Player, Kind, Value)
	print("from " .. Player.UserId .. " " .. tostring(Kind) .. " " .. tostring(Value))
	if Kind == "tell" then
		Board:SetAttribute("Last", Player.UserId .. ">" .. Value)
		Relay:FireClient(All[Value], "told", Player)
		Relay:FireAllClients("all", Player.UserId)
	end
end)
Ask.OnServerInvoke = function(Player, Delay, Value)
	task.wait(Delay)
	return Player.UserId, Value * 10
end
P.meet("ready")
P.meet("told")
P.meet("asked")
-- the server's calls to every client at once
local Answers = {}
for Index, Player in All do
	task.spawn(function()
		local Ok, A, B = pcall(Ask.InvokeClient, Ask, Player, Index)
		Answers[Index] = tostring(Ok) .. " " .. tostring(A) .. " " .. tostring(B)
	end)
end
local Deadline = os.clock() + 30
while (Answers[1] == nil or Answers[2] == nil or Answers[3] == nil) and os.clock() < Deadline do
	task.wait()
end
for Index = 1, 3 do
	print("InvokeClient " .. Index .. " -> " .. tostring(Answers[Index]))
end
-- events to all, two frames of them, then one to each client
for Index = 1, 5 do
	Relay:FireAllClients("burst", Index)
end
task.wait()
for Index = 6, 10 do
	Relay:FireAllClients("burst", Index)
end
for Index, Player in All do
	Relay:FireClient(Player, "only", Index)
end
P.meet("end")
--- client
local Me = P.player()
print("me " .. Me.UserId .. " " .. Me.Name)
local Relay = Storage:WaitForChild("Relay", 30)
local Ask = Storage:WaitForChild("Ask", 30)
local Board = Storage:WaitForChild("Board", 30)
local Events = {}
Relay.OnClientEvent:Connect(function(Kind, Value)
	if Kind == "told" then
		table.insert(Events, "told by " .. (if typeof(Value) == "Instance" then tostring(Value.UserId) else tostring(Value)))
	elseif Kind == "all" then
		table.insert(Events, "all " .. tostring(Value) .. " Last=" .. tostring(Board:GetAttribute("Last")))
	else
		table.insert(Events, tostring(Kind) .. " " .. tostring(Value))
	end
end)
Ask.OnClientInvoke = function(Value)
	task.wait((4 - P.client) * 0.1)
	return Me.UserId * 100 + Value, "c" .. P.client
end
local Order = {}
for _, Player in P.players() do
	table.insert(Order, Player)
end
print("players " .. Ids(Players:GetPlayers()) .. " count " .. #Order)
P.meet("ready")
-- client 1 tells client 2
if P.client == 1 then
	Relay:FireServer("tell", 2)
end
local Deadline = os.clock() + 20
while #Events == 0 or (P.client == 2 and #Events < 2) do
	if os.clock() > Deadline then
		break
	end
	task.wait()
end
for _ = 1, 10 do
	task.wait()
end
print("events " .. table.concat(Events, "; "))
table.clear(Events)
P.meet("told")
-- two calls at once from each client, the later one answered first; the three clients' calls overlap
local Results = {}
local Pending = 2
for Call, Delay in { 0.6 - P.client * 0.1, 0.1 } do
	task.spawn(function()
		local A, B = Ask:InvokeServer(Delay, P.client * 10 + Call)
		table.insert(Results, "call" .. Call .. " -> " .. tostring(A) .. " " .. tostring(B))
		Pending -= 1
	end)
end
Deadline = os.clock() + 20
while Pending > 0 and os.clock() < Deadline do
	task.wait()
end
print("asked " .. table.concat(Results, "; "))
P.meet("asked")
Deadline = os.clock() + 30
while #Events < 11 and os.clock() < Deadline do
	task.wait()
end
print("events " .. table.concat(Events, "; "))
P.meet("end")
