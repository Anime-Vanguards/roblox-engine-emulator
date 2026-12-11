-- parity: identity=4
-- Player:LoadCharacterBlocking called by code holding LocalUser (the command bar's identity 4; src/lua/services.luau, server.luau):
-- a client refuses it as it refuses LoadCharacter. On a server it loads as LoadCharacter does (src/server_tests.rs: r-engine's server
-- runs of a probe have no player, the capture's server has its client's), so the server half prints one fixed line.
local Players = game:GetService("Players")
if game:GetService("RunService"):IsServer() then
	print("a server: src/server_tests.rs")
else
	local Me = Players.LocalPlayer
	for _, Name in { "LoadCharacterBlocking", "LoadCharacter", "LoadCharacterAsync" } do
		print("client " .. Name, P.try(Me[Name], Me))
	end
	print("client blocking, an argument", P.try(Me.LoadCharacterBlocking, Me, 5))
	print("client blocking dot", P.try(Me.LoadCharacterBlocking))
end
