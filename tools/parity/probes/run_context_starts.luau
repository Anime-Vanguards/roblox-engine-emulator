-- parity: identity=4 place=studio
-- Where a client and a server start a Script by its RunContext (Client, Server, Legacy) beside a LocalScript, in every
-- container a game puts scripts in (what a Rojo project with emitLegacyScripts false makes of `.client` and `.server`
-- files): the four parented into each container in one stretch, then the ones that started, in their order. Code at the
-- command bar's identity may write RunContext (identity_four.luau); the scripts run in the game's VM (a client's job runs in
-- a VM of its own), so they log through attributes of a Folder in ReplicatedStorage.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local IS_SERVER = game:GetService("RunService"):IsServer()
local Log = Instance.new("Folder")
Log.Name = "RunContextLog"
Log:SetAttribute("n", 0)
Log.Parent = RS
local HELPER = 'local function L(s) local Log = game:GetService("ReplicatedStorage").RunContextLog local n = Log:GetAttribute("n") + 1 Log:SetAttribute("n", n) Log:SetAttribute("l" .. n, s) end\n'
-- (a playing session has a player with a character; r-engine's harness makes them where it has none)
local player = Players.LocalPlayer or Players:GetPlayers()[1]
if not player then
	-- (r-engine's server run has none: its harness lets one in, Context.Join; the real engine's job has no Context)
	player = Context.Join()
end
local since = time()
while not player.Character and time() - since < 5 do
	task.wait()
end
if not player.Character then
	local model = Instance.new("Model")
	model.Name = player.Name
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Anchored = true
	root.Parent = model
	player.Character = model
	model.Parent = workspace
end
local character = player.Character
local StarterPlayer = game:GetService("StarterPlayer")
local containers = {
	{ "ReplicatedStorage", function() return RS end },
	{ "ReplicatedFirst", function() return game:GetService("ReplicatedFirst") end },
	{ "StarterPlayerScripts", function() return StarterPlayer:FindFirstChildOfClass("StarterPlayerScripts") end },
	{ "StarterCharacterScripts", function() return StarterPlayer:FindFirstChildOfClass("StarterCharacterScripts") end },
	{ "StarterGui", function() return game:GetService("StarterGui") end },
	{ "StarterPack", function() return game:GetService("StarterPack") end },
	{ "Workspace", function() return workspace end },
	{ "ServerScriptService", function() return game:GetService("ServerScriptService") end },
	{ "ServerStorage", function() return game:GetService("ServerStorage") end },
	{ "Lighting", function() return game:GetService("Lighting") end },
	{ "PlayerGui", function() return player:FindFirstChildOfClass("PlayerGui") end },
	{ "Backpack", function() return player:FindFirstChildOfClass("Backpack") end },
	{ "PlayerScripts", function() return player:FindFirstChildOfClass("PlayerScripts") end },
	{ "Character", function() return character end },
}
local kinds = {
	{ "L", "LocalScript" },
	{ "G", "Script", Enum.RunContext.Legacy },
	{ "C", "Script", Enum.RunContext.Client },
	{ "S", "Script", Enum.RunContext.Server },
}
task.wait()
local made = {}
for _, entry in containers do
	local ok, parent = pcall(entry[2])
	if not ok or not parent then
		print("no container " .. entry[1])
		continue
	end
	for _, kind in kinds do
		local s = Instance.new(kind[2])
		s.Name = kind[1] .. "@" .. entry[1]
		if kind[3] then
			s.RunContext = kind[3]
		end
		s.Source = HELPER .. "L(script.Name)"
		s.Parent = parent
		table.insert(made, s)
	end
end
task.wait(0.2)
for i = 1, Log:GetAttribute("n") do
	print("started " .. Log:GetAttribute("l" .. i))
end
for _, s in made do
	s:Destroy()
end
Log:Destroy()
