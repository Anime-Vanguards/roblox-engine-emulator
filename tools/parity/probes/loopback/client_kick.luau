-- parity: loopback clients=2
-- Client 2 kicks its own player (Player:Kick on the client; src/loopback/mod.rs kicked_itself, src/services/players.rs
-- kicked_itself), after trying to kick client 1's. What the server hears of it: the events client 2 fires every frame up to the
-- call and in the call's frame (before and after the call), its InvokeServer made in that frame, the frames from its last event
-- heard to PlayerRemoving (two or three in the measured sessions, printed as a range), the InvokeClient waiting on it, which raises
-- before the deferred PlayerRemoving handler runs; and what
-- client 1 sees and still does. Client 2 sends its lines before it kicks: nothing it sends from its kick's frame on arrives.
local Players = game:GetService("Players")
local Storage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
--- server
Players.CharacterAutoLoads = false
local All = P.players()
local Talk = Instance.new("RemoteEvent")
Talk.Name = "ProbeTalk"
Talk.Parent = Storage
local Ask = Instance.new("RemoteFunction")
Ask.Name = "ProbeAsk"
Ask.OnServerInvoke = function(Player, Label)
	print("invoked by " .. Player.UserId .. ": " .. tostring(Label))
	return Label
end
Ask.Parent = Storage
local Back = Instance.new("RemoteFunction")
Back.Name = "ProbeBack"
Back.Parent = Storage
local Frame, Last, LastFrame = 0, 0, 0
local Removed = nil
local Heard = {}
Talk.OnServerEvent:Connect(function(Player, Label, N)
	if Label == "stream" then
		if Player == All[2] then
			Last, LastFrame = N, Frame
		end
		return
	end
	table.insert(Heard, Player.UserId .. " " .. tostring(Label))
end)
local function Range(Frames)
	return if Frames == 2 or Frames == 3 then "2 to 3" else tostring(Frames)
end
Players.PlayerRemoving:Connect(function(Player)
	Removed = Frame
	print("PlayerRemoving " .. Player.UserId .. ", players " .. #Players:GetPlayers() .. ", frames after its last event "
		.. Range(Frame - LastFrame) .. ", events heard " .. tostring(Last > 20))
end)
RunService.Heartbeat:Connect(function()
	Frame += 1
end)
task.spawn(function()
	local Ok, Error = pcall(Back.InvokeClient, Back, All[2])
	print("InvokeClient " .. tostring(Ok) .. " " .. tostring(Error) .. ", frames after its last event " .. Range(Frame - LastFrame))
end)
P.meet("ready")
local Deadline = os.clock() + 20
while Removed == nil and os.clock() < Deadline do
	task.wait()
end
task.wait(1)
Talk:FireAllClients("after")
task.wait(1)
print("heard from the clients: " .. table.concat(Heard, ", "))
--- client
local Me = Players.LocalPlayer
local All = P.players()
local Talk = Storage:WaitForChild("ProbeTalk", 30)
local Ask = Storage:WaitForChild("ProbeAsk", 30)
local Back = Storage:WaitForChild("ProbeBack", 30)
Back.OnClientInvoke = function()
	task.wait(60)
end
local Removing = {}
Players.PlayerRemoving:Connect(function(Player)
	table.insert(Removing, Player.UserId)
end)
local Heard = 0
Talk.OnClientEvent:Connect(function()
	Heard += 1
end)
P.meet("ready")
if P.client == 2 then
	local Other = All[1]
	local Ok, Error = pcall(Other.Kick, Other, "out")
	print("kicking player 1: " .. tostring(Ok) .. " " .. tostring(Error) .. ", players " .. #Players:GetPlayers())
	-- (its lines go to the server now, while they still can)
	__LoopbackFinish(__LoopbackLines, __LoopbackRealPrint)
	table.clear(__LoopbackLines)
	local Sent, Kicked = 0, false
	RunService.PreSimulation:Connect(function()
		if not Kicked then
			Sent += 1
			Talk:FireServer("stream", Sent)
		end
	end)
	for _ = 1, 30 do
		task.wait()
	end
	Talk:FireServer("in the call's frame, before")
	task.spawn(function()
		Ask:InvokeServer("in the call's frame")
	end)
	Me:Kick("bye")
	Kicked = true
	Talk:FireServer("in the call's frame, after")
	task.wait(0.5)
	Talk:FireServer("later")
	task.wait(3)
	return
end
local Deadline = os.clock() + 20
while #Removing == 0 and os.clock() < Deadline do
	task.wait()
end
task.wait(0.5)
Talk:FireServer("client 1 after the leave")
task.wait(2)
print("removing " .. table.concat(Removing, " ") .. ", players " .. #Players:GetPlayers() .. ", heard the server after it " .. Heard)
