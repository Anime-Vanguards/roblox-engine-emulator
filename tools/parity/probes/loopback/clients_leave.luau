-- parity: loopback clients=3
-- One of three real clients leaves while calls wait on it and on the others (src/loopback, a session of several clients): the
-- server kicks client 2 while its InvokeClient to client 2 waits and client 2's InvokeServer and client 1's wait on the server,
-- and while the server's InvokeClient to client 3 waits on client 3. What raises and what returns, what the two clients left
-- see of the departure, and that what they send next reaches the server and the server's next events reach them alone.
local Storage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
--- server
Players.CharacterAutoLoads = false
local All = P.players()
local Talk = Instance.new("RemoteEvent")
Talk.Name = "Talk"
Talk.Parent = Storage
local Ask = Instance.new("RemoteFunction")
Ask.Name = "Ask"
Ask.Parent = Storage
local Heard = {}
Talk.OnServerEvent:Connect(function(Player, Label)
	table.insert(Heard, Player.UserId .. " " .. tostring(Label))
end)
Ask.OnServerInvoke = function(Player, Delay)
	task.wait(Delay)
	return "answer" .. Player.UserId
end
local Removed = false
Players.PlayerRemoving:Connect(function(Player)
	Removed = true
	print("removing " .. Player.UserId .. " players " .. #Players:GetPlayers())
end)
P.meet("ready")
local Outcomes = {}
for _, Index in { 2, 3 } do
	task.spawn(function()
		local Ok, Result = pcall(Ask.InvokeClient, Ask, All[Index], Index)
		local Text = string.gsub(tostring(Result), "Player %S+ disconnected", "Player <name> disconnected")
		Outcomes[Index] = tostring(Ok) .. " " .. Text
	end)
end
P.meet("waiting")
All[2]:Kick("probe")
local Deadline = os.clock() + 30
while not Removed and os.clock() < Deadline do
	task.wait()
end
while (Outcomes[2] == nil or Outcomes[3] == nil) and os.clock() < Deadline do
	task.wait()
end
print("InvokeClient 2 -> " .. tostring(Outcomes[2]))
print("InvokeClient 3 -> " .. tostring(Outcomes[3]))
P.meet("left", 2)
for _ = 1, 30 do
	task.wait()
end
table.sort(Heard)
print("heard " .. table.concat(Heard, "; "))
Talk:FireAllClients("after")
P.meet("end", 2)
--- client
local Talk = Storage:WaitForChild("Talk", 30)
local Ask = Storage:WaitForChild("Ask", 30)
local Events = {}
Talk.OnClientEvent:Connect(function(Label)
	table.insert(Events, Label)
end)
Ask.OnClientInvoke = function(Index)
	-- (client 2's answer would come after its kick; client 3's a little later than the kick too)
	task.wait(if Index == 2 then 10 else 2)
	return "client" .. P.client
end
local Removing = {}
Players.PlayerRemoving:Connect(function(Player)
	table.insert(Removing, Player.UserId)
end)
P.meet("ready")
local Answer
task.spawn(function()
	-- client 1's call outlasts client 2's kick; client 2's never comes back
	if P.client ~= 3 then
		Answer = Ask:InvokeServer(if P.client == 1 then 2 else 3)
	end
end)
P.meet("waiting")
if P.client == 2 then
	-- (client 2 sends its lines now, at its end: Kick closes its connection a second later, and nothing it sends after
	-- reaches the server)
	print("waiting before the kick")
	return
end
local Deadline = os.clock() + 30
while #Removing == 0 and os.clock() < Deadline do
	task.wait()
end
print("removing " .. table.concat(Removing, ",") .. " players " .. #Players:GetPlayers())
P.meet("left")
Talk:FireServer("next" .. P.client)
Deadline = os.clock() + 20
while #Events == 0 and os.clock() < Deadline do
	task.wait()
end
Deadline = os.clock() + 20
while P.client == 1 and Answer == nil and os.clock() < Deadline do
	task.wait()
end
print("events " .. table.concat(Events, ",") .. " answer " .. tostring(Answer))
P.meet("end")
