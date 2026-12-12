-- parity: loopback
-- A client kicks its own player (Player:Kick on the client; src/lua/services.luau, src/loopback/mod.rs kicked_itself): what the
-- call returns (a second one too, a number and a table for the message), what the client sees right after and later (its player,
-- Players, its character, its ClientReplicator, the server's events and replication, its InvokeServer calls), and that its frames
-- and scripts go on. The server publishes its lines first: nothing reaches it from the client's kick on. What the server sees is
-- client_kick.luau's.
local Players = game:GetService("Players")
local Storage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local LogService = game:GetService("LogService")
--- server
Players.CharacterAutoLoads = false
local Me = P.player()
local Tick = Instance.new("RemoteEvent")
Tick.Name = "ProbeTick"
Tick.Parent = Storage
local Call = Instance.new("RemoteFunction")
Call.Name = "ProbeCall"
Call.OnServerInvoke = function(_, Label)
	task.wait(0.5)
	return Label
end
Call.Parent = Storage
local Counter = Instance.new("IntValue")
Counter.Name = "ProbeCounter"
Counter.Parent = Storage
local Body = Instance.new("Model")
Body.Name = "Body"
Body.Parent = workspace
Me.Character = Body
P.meet("ready")
print("players " .. #Players:GetPlayers())
__LoopbackFinish(__LoopbackLines, __LoopbackRealPrint)
P.meet("published")
local Frame = 0
local Ticking = RunService.Heartbeat:Connect(function()
	Frame += 1
	Counter.Value = Frame
	Counter:SetAttribute("Frame", Frame)
	if Me.Parent == Players then
		Tick:FireClient(Me, Frame)
	end
end)
task.wait(4)
Ticking:Disconnect()
--- client
local Me = Players.LocalPlayer
local Tick = Storage:WaitForChild("ProbeTick", 30)
local Call = Storage:WaitForChild("ProbeCall", 30)
local Counter = Storage:WaitForChild("ProbeCounter", 30)
local Network = game:GetService("NetworkClient")
local Replicator = Network:FindFirstChildOfClass("ClientReplicator")
local Order = {}
local function Note(Text)
	table.insert(Order, Text)
end
local Heard, Changes, Attributes = 0, 0, 0
Tick.OnClientEvent:Connect(function()
	Heard += 1
end)
Counter.Changed:Connect(function()
	Changes += 1
end)
Counter.AttributeChanged:Connect(function()
	Attributes += 1
end)
local Warned = {}
LogService.MessageOut:Connect(function(Message, Kind)
	if string.find(Message, "expects a string", 1, true) then
		table.insert(Warned, tostring(Kind) .. " " .. string.match(Message, "^[^\n]*"))
	end
end)
Replicator.Destroying:Connect(function()
	Note("replicator Destroying")
end)
Network.ChildRemoved:Connect(function(Child)
	Note("NetworkClient ChildRemoved " .. Child.ClassName)
end)
Replicator.AncestryChanged:Connect(function(_, Parent)
	Note("replicator AncestryChanged " .. tostring(Parent))
end)
Players.PlayerRemoving:Connect(function()
	Note("PlayerRemoving")
end)
Me.AncestryChanged:Connect(function()
	Note("me AncestryChanged")
end)
Me.CharacterRemoving:Connect(function()
	Note("CharacterRemoving")
end)
P.meet("ready")
P.meet("published")
for _ = 1, 20 do
	task.wait()
end
local Waiting = "waiting"
task.spawn(function()
	Waiting = tostring(Call:InvokeServer("before"))
end)
task.wait()
local Before = { Heard, Changes, Attributes }
local First = table.pack(Me:Kick("bye"))
local Second = table.pack(pcall(Me.Kick, Me))
local Third = table.pack(pcall(Me.Kick, Me, 7))
local Fourth = table.pack(pcall(Me.Kick, Me, {}))
print("returned " .. First.n .. ", again " .. Second.n .. " " .. tostring(Second[1]) .. ", a number " .. tostring(Third[1]) .. ", a table " .. tostring(Fourth[1]))
print("in the call's frame: " .. #Order .. " events, NetworkClient " .. #Network:GetChildren() .. ", Parent " .. tostring(Me.Parent) .. ", players " .. #Players:GetPlayers())
local Later = "waiting"
task.spawn(function()
	Later = tostring(Call:InvokeServer("after"))
end)
local Fired = pcall(Tick.FireServer, Tick, "after")
task.wait()
print("next frame: " .. table.concat(Order, ", ") .. "; NetworkClient " .. #Network:GetChildren())
local Frames = 0
local Beat = RunService.Heartbeat:Connect(function()
	Frames += 1
end)
task.wait(2.5)
Beat:Disconnect()
print("later: Parent " .. tostring(Me.Parent) .. ", players " .. #Players:GetPlayers() .. ", Character " .. tostring(Me.Character)
	.. ", events " .. #Order .. ", heard " .. (Heard - Before[1]) .. ", changes " .. (Changes - Before[2]) .. ", attributes "
	.. (Attributes - Before[3]) .. ", InvokeServer " .. Waiting .. " / " .. Later .. ", FireServer " .. tostring(Fired)
	.. ", frames go on " .. tostring(Frames > 100))
print("warned: " .. table.concat(Warned, "; "))
