-- The refusals of a side that need a player in the game: a server's, of calls that name one who is or is not there, and its write of
-- Player.HasVerifiedBadge.
--- server
local Players = game:GetService("Players")
local Player = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
local function Say(Label, Service, Name, ...)
	local Object = game:GetService(Service)
	local Ok, Text = pcall(Object[Name], Object, ...)
	print(`{Label}: {if Ok then "ok" else Text}`)
end
local Own = Player.UserId
for _, Service in { "Chat", "TextChatService" } do
	Say(Service .. " another", Service, "CanUserChatAsync", Own + 1)
	Say(Service .. " another as text", Service, "CanUserChatAsync", tostring(Own + 1))
	Say(Service .. " own, another", Service, "CanUsersChatAsync", Own, Own + 1)
	Say(Service .. " another, own", Service, "CanUsersChatAsync", Own + 1, Own)
end
Say("another, own", "TextChatService", "CanUsersDirectChatAsync", Own + 1, { Own })
Say("own, nobody", "TextChatService", "CanUsersDirectChatAsync", Own, {})
Say("details", "TeleportService", "PromptExperienceDetailsAsync", Player, 5)
Say("invite", "SocialService", "CanSendGameInviteAsync", Player)
Say("campaign nil", "AdService", "GetCampaignEligibilityAsync", "x", nil)
Say("campaign long", "AdService", "GetCampaignEligibilityAsync", string.rep("x", 37), Player)
Say("transfer receiver", "MarketplaceService", "PromptRobuxTransferAsync", Player, 0, 0)
Say("transfer amount", "MarketplaceService", "PromptRobuxTransferAsync", Player, 5, 0)
for _, Name in { "GetTopbarTransparency", "SetTopbarTransparency" } do
	local Gui = Player:WaitForChild("PlayerGui")
	print(Name, pcall(Gui[Name], Gui, 0.5))
end
for _, Case in { { "true", true }, { "false", false }, { "nil" }, { "'x'", "x" }, { "{}", {} } } do
	print("HasVerifiedBadge", Case[1], pcall(function()
		Player.HasVerifiedBadge = Case[2]
	end))
end
print(Player.HasVerifiedBadge)
--- client
print("client")
