-- parity: loopback clients=2 place=studio
-- Whose characters a client fills with its character sounds (src/world/character_sounds.rs): each client's view of both players'
-- root parts (the Sounds in each, by name, in order), the server's, and a character a server script makes for no player.
local Players = game:GetService("Players")
local function Holds(C)
	local Root = C and C:FindFirstChild("HumanoidRootPart")
	if not Root then
		return "no root"
	end
	local Names = {}
	for _, X in Root:GetChildren() do
		if X:IsA("Sound") then
			table.insert(Names, X.Name)
		end
	end
	return #Names .. " " .. table.concat(Names, ",")
end
--- server
Players.CharacterAutoLoads = false
local All = P.players()
for _, Player in All do
	Player.CanLoadCharacterAppearance = false
end
-- a character no player has: a clone of the first one, put in the Workspace
P.meet("ready")
for I = 1, P.clients do
	All[I]:LoadCharacter()
end
All[1].Character.Archivable = true
local Npc = All[1].Character:Clone()
Npc.Name = "Npc"
Npc.Parent = workspace
task.wait(1)
P.meet("loaded")
for I = 1, P.clients do
	print("player " .. I .. " " .. Holds(All[I].Character))
end
print("npc " .. Holds(Npc))
P.meet("end")
--- client
P.meet("ready")
local All = P.players()
local Deadline = os.clock() + 10
local function Ready()
	for I = 1, P.clients do
		if not (All[I] and All[I].Character and All[I].Character:FindFirstChild("HumanoidRootPart")) then
			return false
		end
	end
	return workspace:FindFirstChild("Npc") ~= nil
end
while not Ready() and os.clock() < Deadline do
	task.wait()
end
task.wait(1)
P.meet("loaded")
for I = 1, P.clients do
	print("player " .. I .. " " .. Holds(All[I] and All[I].Character))
end
print("npc " .. Holds(workspace:FindFirstChild("Npc")))
P.meet("end")
