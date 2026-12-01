-- parity: loopback place=studio clients=2
-- When a joining player's character comes (Players.CharacterAutoLoads, src/services/players.rs JOIN_LOAD_DELAY, src/lua/server.luau
-- JOIN_APPEARANCE): frames from the server's PlayerAdded to its CharacterAdded for a player whose load takes no appearance
-- (CanLoadCharacterAppearance off) and for one whose load takes the avatar's (the default R15). The appearance comes from Roblox's
-- web, so its wait is printed as a range.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Frame = 0
RunService.Heartbeat:Connect(function()
	Frame += 1
end)
--- server
local Rows = {}
Players.PlayerAdded:Connect(function(Player)
	local Joined = Frame
	local Takes = Player.UserId == 2
	Player.CanLoadCharacterAppearance = Takes
	local Label = if Takes then "with the appearance" else "without the appearance"
	Player.CharacterAdded:Connect(function()
		local After = Frame - Joined
		local Range = if Takes then (if After >= 25 and After <= 70 then "25 to 70" else tostring(After)) else (if After >= 2 and After <= 4 then "2 to 4" else tostring(After))
		table.insert(Rows, Player.UserId .. ": " .. Label .. ", CharacterAdded " .. Range .. " frames after PlayerAdded")
	end)
	Player.CharacterAppearanceLoaded:Connect(function()
		table.insert(Rows, Player.UserId .. ": " .. Label .. ", CharacterAppearanceLoaded with its character in place " .. tostring(Player.Character ~= nil))
	end)
end)
local All = P.players()
local Deadline = os.clock() + 60
while os.clock() < Deadline and not (All[1] and All[1].Character and All[2] and All[2].Character) do
	task.wait()
end
task.wait(0.5)
P.meet("end")
table.sort(Rows)
for _, Row in Rows do
	print(Row)
end
--- client
P.meet("end")
