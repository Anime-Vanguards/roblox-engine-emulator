-- parity: loopback
-- A User over the network: what Player.User is on each side in a place with no GameId (the server's carries the player's user id, the
-- client's none), what a RemoteEvent and a RemoteFunction deliver each way, and what one counts towards an UnreliableRemoteEvent's ceiling
local Experience, OAuth = Enum.DomainType:FromValue(1), Enum.DomainType:FromValue(3)
local Players = game:GetService("Players")
local fromId: any, fromString: any = (User :: any).fromId, (User :: any).fromString
local function show(Value)
	if typeof(Value) ~= "User" then
		return typeof(Value) .. " " .. tostring(Value)
	end
	local Taken = P.try(function()
		local Address = Players:GetUserThumbnailAsync(Value, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
		return string.match(Address, "id=(%-?%d+)")
	end)
	return "User " .. tostring(Value) .. " id " .. P.num(Value.Id) .. " taken " .. Taken .. " found " .. P.try(function() return Players:GetPlayerByUserId(Value) ~= nil end)
end
local function sent(Player)
	return Player.User, fromId(5, OAuth, 7), fromString(tostring(fromId(6, Experience, 7))), { Player.User, 5 }, { k = fromId(9, Experience, 1) }, { [fromId(5, OAuth, 7)] = 1 }, fromId(Player.UserId, Experience, 7), fromId(-5, Experience, -7)
end
local function report(Tag, ...)
	local Got = table.pack(...)
	for Index = 1, Got.n do
		local Value = Got[Index]
		if type(Value) == "table" then
			for Key, Item in Value do
				print(Tag, Index, tostring(Key), show(Item))
			end
		else
			print(Tag, Index, show(Value))
		end
	end
end
--- server
local Player: any = P.player()
print("own", show(Player.User))
local Storage = game:GetService("ReplicatedStorage")
local Remote = Instance.new("RemoteEvent")
Remote.Name = "UserRemote"
Remote.Parent = Storage
local Function = Instance.new("RemoteFunction")
Function.Name = "UserFunction"
Function.OnServerInvoke = function(_, ...)
	return ...
end
Function.Parent = Storage
local Unreliable = Instance.new("UnreliableRemoteEvent")
Unreliable.Name = "UserUnreliable"
Unreliable.Parent = Storage
local Got
Remote.OnServerEvent:Connect(function(_, ...)
	Got = table.pack(...)
end)
P.meet("made")
P.meet("connected")
Remote:FireClient(Player, sent(Player))
P.meet("fired")
P.meet("answered")
for _ = 1, 30 do
	if Got then
		break
	end
	task.wait(0.05)
end
report("server got", table.unpack(Got, 1, Got.n))
P.meet("done")
--- client
local Player: any = P.player()
print("own", show(Player.User))
P.meet("made")
local Storage = game:GetService("ReplicatedStorage")
local Remote = Storage:WaitForChild("UserRemote")
local Function = Storage:WaitForChild("UserFunction")
local Unreliable = Storage:WaitForChild("UserUnreliable")
local Got
Remote.OnClientEvent:Connect(function(...)
	Got = table.pack(...)
end)
P.meet("connected")
P.meet("fired")
for _ = 1, 30 do
	if Got then
		break
	end
	task.wait(0.05)
end
report("client got", table.unpack(Got, 1, Got.n))
Remote:FireServer(sent(Player))
P.meet("answered")
report("invoked", Function:InvokeServer(sent(Player)))
local Seen
game:GetService("LogService").MessageOut:Connect(function(Message)
	if string.find(Message, "went over by", 1, true) then
		Seen = string.match(Message, "went over by: (%d+) bytes")
	end
end)
local function size(Name, ...)
	Seen = nil
	Unreliable:FireServer(string.rep("x", 1200), ...)
	task.wait()
	task.wait()
	print("over by", Name, Seen)
end
size("text alone")
size("a User", fromId(5, OAuth, 7))
size("two Users", fromId(5, OAuth, 7), fromId(6, Experience, 2 ^ 40))
size("a User of big ids", fromId(2 ^ 53, OAuth, 2 ^ 53))
size("a User of negative ids", fromId(-5, OAuth, -7))
size("Player.User", Player.User)
size("fromString", fromString("U1.AQAAAAAAAAAAAAAAAAAAAAA"))
size("in a table", { fromId(5, OAuth, 7) })
P.meet("done")
