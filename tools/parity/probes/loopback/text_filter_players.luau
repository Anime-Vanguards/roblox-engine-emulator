-- parity: loopback players=2
-- Who TextService:FilterStringAsync and a TextFilterResult take for connected (public issue 76): the sender and the target in a
-- PlayerAdded handler, while both are in the game, in a PlayerRemoving handler, and once the sender or the target has left; a result
-- kept from before; and that a result does not reach a client. The second player is the real engine's second client, which runs
-- nothing; r-engine's server's harness lets it in (Context.Join).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
--- server
local TextService = game:GetService("TextService")
local Remote = Instance.new("RemoteEvent")
Remote.Name = "FilterRemote"
Remote.Parent = ReplicatedStorage
-- a call's outcome, and whether it yielded (a thread deferred before it has run when it returns)
local function Call(Name, Function)
	local Ran = false
	task.defer(function()
		Ran = true
	end)
	local Results = table.pack(pcall(Function))
	local Outcome = if not Results[1] then "error " .. P.err(Results[2])
		elseif typeof(Results[2]) == "Instance" then "ok " .. Results[2].ClassName
		else "ok " .. tostring(Results[2])
	print(Name, Outcome, if Ran then "yielded" else "now")
	return Results[2]
end
local function Use(Name, Result, From, To)
	Call(Name .. " broadcast", function()
		return Result:GetNonChatStringForBroadcastAsync()
	end)
	Call(Name .. " for the sender", function()
		return Result:GetNonChatStringForUserAsync(From)
	end)
	Call(Name .. " for the other", function()
		return Result:GetNonChatStringForUserAsync(To)
	end)
end
local First, Second
Players.PlayerAdded:Connect(function(Player)
	if First then
		return
	end
	First = Player
	local Result = Call("in PlayerAdded", function()
		return TextService:FilterStringAsync("added", Player.UserId)
	end)
	Call("in PlayerAdded, for the player", function()
		return Result:GetNonChatStringForUserAsync(Player.UserId)
	end)
end)
local One = P.player()
if Context then
	Context.Join({ identity = { name = "Second", userId = 102 } })
end
while #Players:GetPlayers() < 2 do
	task.wait()
end
for _, Player in Players:GetPlayers() do
	if Player ~= One then
		Second = Player
	end
end
P.meet("both")
local OneId, SecondId = One.UserId, Second.UserId
local Kept = Call("from the first", function()
	return TextService:FilterStringAsync("kept", OneId)
end)
local KeptSecond = Call("from the second", function()
	return TextService:FilterStringAsync("second's", SecondId)
end)
Use("first's result", Kept, OneId, SecondId)
Use("second's result", KeptSecond, SecondId, OneId)
Remote:FireClient(One, Kept, "after")
P.meet("sent")
Players.PlayerRemoving:Connect(function(Player)
	if Player ~= Second then
		return
	end
	Call("in PlayerRemoving, from it", function()
		return TextService:FilterStringAsync("leaving", SecondId)
	end)
	Use("in PlayerRemoving, first's result", Kept, OneId, SecondId)
end)
Second:Kick()
while Second.Parent do
	task.wait()
end
task.wait(0.5)
Call("after it left, from it", function()
	return TextService:FilterStringAsync("left", SecondId)
end)
Use("after it left, first's result", Kept, OneId, SecondId)
Use("after it left, its result", KeptSecond, SecondId, OneId)
Call("after it left, its result's chat", function()
	return KeptSecond:GetChatForUserAsync(OneId)
end)
Call("after it left, chat for it", function()
	return Kept:GetChatForUserAsync(SecondId)
end)
P.meet("end")
--- client
local Remote = ReplicatedStorage:WaitForChild("FilterRemote")
local Got
Remote.OnClientEvent:Connect(function(...)
	Got = table.pack(...)
end)
P.meet("both")
P.meet("sent")
task.wait(0.2)
print("the client got", if Got then Got.n else "nothing", Got and tostring(Got[1]), Got and Got[2])
P.meet("end")
