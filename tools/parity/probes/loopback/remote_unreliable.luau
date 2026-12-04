-- parity: loopback
-- UnreliableRemoteEvent's rules beside RemoteEvent's, each way: events sent before anything is connected (10, then 300, which
-- passes a RemoteEvent's queue of 256), the order 40 unreliable and 40 reliable events sent in turn in one frame arrive in, an
-- instance made in the same frame as the event that carries it (and one the receiver never gets, inside a table too), one sent
-- through a remote made in that frame, and through one destroyed right after the call, FireAllClients, and OnClientEvent's
-- Once and Wait. Printed: what each handler got, in order, and the warnings and errors each side logged.
local Storage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local LogService = game:GetService("LogService")
local Logged = {}
LogService.MessageOut:Connect(function(Message, Kind)
	if Kind ~= Enum.MessageType.MessageOutput and not string.find(Message, "__Loopback", 1, true) then
		table.insert(Logged, Kind.Name .. " " .. (string.gsub(string.gsub(Message, "\n.*", ""), "%d%d%d+", "N")))
	end
end)
local function Logs()
	local Text = table.concat(Logged, " / ")
	table.clear(Logged)
	return Text
end
local function Range(List)
	if #List == 0 then
		return "none"
	end
	local Sorted = true
	for Index = 2, #List do
		if List[Index] ~= List[Index - 1] + 1 then
			Sorted = false
		end
	end
	return #List .. " from " .. List[1] .. " to " .. List[#List] .. (if Sorted then "" else " out of order")
end
local function Show(Value)
	if typeof(Value) == "Instance" then
		return Value.Name
	elseif typeof(Value) == "table" then
		local Parts = {}
		for Key, Item in Value do
			table.insert(Parts, tostring(Key) .. "=" .. (if typeof(Item) == "Instance" then Item.Name else tostring(Item)))
		end
		table.sort(Parts)
		return "{" .. table.concat(Parts, " ") .. "}"
	end
	return tostring(Value)
end
local function Make(Class, Name)
	local Remote = Instance.new(Class)
	Remote.Name = Name
	Remote.Parent = Storage
	return Remote
end
--- server
local Player = P.player()
local Few = Make("UnreliableRemoteEvent", "Few")
local Many = Make("UnreliableRemoteEvent", "Many")
local Up = Make("UnreliableRemoteEvent", "Up")
local UpMany = Make("UnreliableRemoteEvent", "UpMany")
local Mixed = Make("UnreliableRemoteEvent", "Mixed")
local MixedReliable = Make("RemoteEvent", "MixedReliable")
local Carry = Make("UnreliableRemoteEvent", "Carry")
local CarryReliable = Make("RemoteEvent", "CarryReliable")
local Everyone = Make("UnreliableRemoteEvent", "Everyone")
local Doomed = Make("UnreliableRemoteEvent", "Doomed")
local ServerOnly = Instance.new("Folder")
ServerOnly.Name = "ServerOnly"
ServerOnly.Parent = game:GetService("ServerStorage")
-- the client's events, in the order they arrive
local Order = {}
Mixed.OnServerEvent:Connect(function(_, Tag)
	table.insert(Order, Tag)
end)
MixedReliable.OnServerEvent:Connect(function(_, Tag)
	table.insert(Order, Tag)
end)
local Carried = {}
Carry.OnServerEvent:Connect(function(From, Tag, Value)
	table.insert(Carried, Tag .. "=" .. Show(Value) .. (if From == Player then "" else " from another"))
end)
P.meet("ready")
-- before anything is connected
for Index = 1, 10 do
	Few:FireClient(Player, Index)
end
for Index = 1, 300 do
	Many:FireClient(Player, Index)
end
-- one frame: unreliable and reliable in turn, then instances made in this frame
RunService.Heartbeat:Once(function()
	for Index = 1, 40 do
		Mixed:FireClient(Player, "u" .. Index)
		MixedReliable:FireClient(Player, "r" .. Index)
	end
	local Fresh = Instance.new("Part")
	Fresh.Name = "Fresh"
	Fresh.Anchored = true
	Fresh.Parent = workspace
	Carry:FireClient(Player, "fresh", Fresh)
	CarryReliable:FireClient(Player, "fresh", Fresh)
	Carry:FireClient(Player, "server-only", ServerOnly)
	Carry:FireClient(Player, "in-table", { Fresh, ServerOnly, 3 })
	local Made = Make("UnreliableRemoteEvent", "Made")
	Made:FireClient(Player, "made")
	Doomed:FireClient(Player, "doomed")
	Doomed:Destroy()
	Everyone:FireAllClients("all", 1)
	Everyone:FireAllClients("all", 2)
end)
P.meet("fired")
P.meet("client fired")
for _ = 1, 30 do
	task.wait()
end
local Got, GotMany = {}, {}
Up.OnServerEvent:Connect(function(_, Index)
	table.insert(Got, Index)
end)
UpMany.OnServerEvent:Connect(function(_, Index)
	table.insert(GotMany, Index)
end)
for _ = 1, 10 do
	task.wait()
end
print("late handler got " .. Range(Got))
print("late handler of many got " .. Range(GotMany))
print("order " .. table.concat(Order, " "))
print("carried " .. table.concat(Carried, " | "))
print("server logs: " .. Logs())
--- client
local Few = Storage:WaitForChild("Few")
local Many = Storage:WaitForChild("Many")
local Up = Storage:WaitForChild("Up")
local UpMany = Storage:WaitForChild("UpMany")
local Mixed = Storage:WaitForChild("Mixed")
local MixedReliable = Storage:WaitForChild("MixedReliable")
local Carry = Storage:WaitForChild("Carry")
local CarryReliable = Storage:WaitForChild("CarryReliable")
local Everyone = Storage:WaitForChild("Everyone")
local Doomed = Storage:WaitForChild("Doomed")
local Order, Carried, Once, Made, Lost = {}, {}, {}, {}, {}
Mixed.OnClientEvent:Connect(function(Tag)
	table.insert(Order, Tag)
end)
MixedReliable.OnClientEvent:Connect(function(Tag)
	table.insert(Order, Tag)
end)
Carry.OnClientEvent:Connect(function(Tag, Value)
	table.insert(Carried, Tag .. "=" .. Show(Value))
end)
CarryReliable.OnClientEvent:Connect(function(Tag, Value)
	table.insert(Carried, "reliable " .. Tag .. "=" .. Show(Value))
end)
Everyone.OnClientEvent:Once(function(Tag, Index)
	table.insert(Once, Tag .. Index)
end)
local Waited
task.spawn(function()
	Waited = table.pack(Everyone.OnClientEvent:Wait())
end)
Doomed.OnClientEvent:Connect(function(Tag)
	table.insert(Lost, Tag)
end)
Storage.ChildAdded:Connect(function(Child)
	if Child.Name == "Made" then
		Child.OnClientEvent:Connect(function(Tag)
			table.insert(Made, Tag)
		end)
	end
end)
P.meet("ready")
P.meet("fired")
for _ = 1, 30 do
	task.wait()
end
local First, Second, Third = {}, {}, {}
Few.OnClientEvent:Connect(function(Index)
	table.insert(First, Index)
end)
Few.OnClientEvent:Connect(function(Index)
	table.insert(Second, Index)
end)
Many.OnClientEvent:Connect(function(Index)
	table.insert(Third, Index)
end)
for _ = 1, 10 do
	task.wait()
end
print("first handler got " .. Range(First))
print("second handler got " .. Range(Second))
print("many handler got " .. Range(Third))
print("order " .. table.concat(Order, " "))
print("carried " .. table.concat(Carried, " | "))
print("made in the frame got " .. (if #Made == 0 then "none" else table.concat(Made, " ")))
print("destroyed after the call got " .. (if #Lost == 0 then "none" else table.concat(Lost, " ")) .. ", parent " .. tostring(Doomed.Parent))
print("once got " .. table.concat(Once, " ") .. ", wait got " .. (if Waited then Waited.n .. " " .. table.concat(Waited, " ", 1, Waited.n) else "nothing"))
print("client logs: " .. Logs())
-- the client's turn: before the server connects, then in turn with reliable events
for Index = 1, 10 do
	Up:FireServer(Index)
end
for Index = 1, 300 do
	UpMany:FireServer(Index)
end
for Index = 1, 40 do
	Mixed:FireServer("u" .. Index)
	MixedReliable:FireServer("r" .. Index)
end
Carry:FireServer("own", Instance.new("Folder"))
Carry:FireServer("shared", workspace:FindFirstChild("Fresh"))
P.meet("client fired")
