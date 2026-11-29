-- The methods one side of a game refuses, each called on the side that refuses it with arguments its casts take: what it raises (a few
-- log a line and answer, or log one and raise), then, for some, what comes first: a missing argument, a cast, a check of the method's
-- own, a thread that cannot yield, a self of another class. Nothing runs: every call is refused.
local Server = game:GetService("RunService"):IsServer()
local Player = game:GetService("Players").LocalPlayer
local Heard = {}
game:GetService("LogService").MessageOut:Connect(function(Message, Type)
	-- (the session's own lines, asset requests above all, are not the probe's)
	for _, Own in { "badges can only", "ConfigService:", "TeleportToPrivateServer", "expects a string" } do
		if Type ~= Enum.MessageType.MessageOutput and string.find(Message, Own, 1, true) then
			table.insert(Heard, Type.Name .. ": " .. string.split(Message, "\n")[1])
			return
		end
	end
end)
local function Say(Label, Method, ...)
	table.clear(Heard)
	local Now = true
	local Text
	local Thread = task.spawn(function(...)
		local Results = table.pack(pcall(Method, ...))
		Text = (if Results[1] then "ok " else "") .. tostring(Results[2])
	end, ...)
	if not Text then
		Now = false
		pcall(task.cancel, Thread)
	end
	task.wait()
	print(`{Label}: {if Now then Text else "waits"}{if #Heard > 0 then " [" .. table.concat(Heard, " / ") .. "]" else ""}`)
end
local function Of(Name)
	return if Name == "DataModel" then game elseif Name == "AudioPlayer" then Instance.new("AudioPlayer") elseif Name == "PlayerGui" then Player.PlayerGui else game:GetService(Name)
end
local Folder = Instance.new("Folder")
local Description = Instance.new("HumanoidDescription")
local R15 = Enum.HumanoidRigType.R15
local Asset = Enum.AvatarItemType.Asset
local function Handler() end

local Refused = if Server
	then {
		{ "AdService", "GetAdAvailabilityNowAsync", Enum.AdFormat:GetEnumItems()[1] },
		{ "AdService", "GetCampaignEligibilityAsync", "x" },
		{ "AdService", "GetCampaignEligibilityAsync", string.rep("x", 37) },
		{ "AdService", "RegisterAdOpportunityAsync", Folder },
		{ "AdService", "RegisterDisclosureButton", Instance.new("TextButton"), "x" },
		{ "AdService", "RegisterImpressionSource", Folder, "x" },
		{ "AudioPlayer", "Play", 5 },
		{ "AudioPlayer", "Stop", 0 },
		{ "AvatarCreationService", "LoadAvatar2DPreviewAsync", "x" },
		{ "AvatarEditorService", "GetFavorite", 1, Asset },
		{ "AvatarEditorService", "GetFavoriteAsync", 1, Asset },
		{ "AvatarEditorService", "GetInventory", {} },
		{ "AvatarEditorService", "GetInventoryAsync", {} },
		{ "AvatarEditorService", "GetOutfits" },
		{ "AvatarEditorService", "GetOutfitsAsync" },
		{ "AvatarEditorService", "PromptAllowInventoryReadAccess" },
		{ "AvatarEditorService", "PromptCreateOutfit", Description, R15 },
		{ "AvatarEditorService", "PromptDeleteOutfit", 1 },
		{ "AvatarEditorService", "PromptRenameOutfit", 1 },
		{ "AvatarEditorService", "PromptSaveAvatar", Description, R15 },
		{ "AvatarEditorService", "PromptSetFavorite", 1, Asset, true },
		{ "AvatarEditorService", "PromptUpdateOutfit", 0, Description, R15 },
		{ "CaptureService", "CaptureScreenshot", Handler },
		{ "CaptureService", "PromptCaptureGalleryPermissionAsync", Enum.CaptureGalleryPermission:GetEnumItems()[1] },
		{ "CaptureService", "PromptSaveCapturesToGallery", {}, Handler },
		{ "CaptureService", "PromptShareCapture", Content.none, "x", Handler, Handler },
		{ "CaptureService", "TakeScreenshotCaptureAsync", Handler },
		{ "Chat", "CanUserChatAsync", 5 },
		{ "Chat", "CanUsersChatAsync", 5, 6 },
		{ "Chat", "RegisterChatCallback", Enum.ChatCallbackType.OnCreatingChatWindow, Handler },
		{ "Chat", "RegisterChatCallback", "OnClientSendingMessage", Handler },
		{ "Chat", "RegisterChatCallback", Enum.ChatCallbackType.OnClientFormattingMessage, Handler },
		{ "Chat", "SetBubbleChatSettings", {} },
		{ "ExperienceNotificationService", "CanPromptOptInAsync" },
		{ "ExperienceNotificationService", "PromptOptIn" },
		{ "GenerationService", "LoadGeneratedMeshAsync", "x" },
		{ "GroupService", "PromptJoinAsync", 1 },
		{ "MarketplaceService", "GetSubscriptionProductInfoAsync", "x" },
		{ "MarketplaceService", "RecommendTopProductsAsync", {} },
		{ "PlayerViewService", "GetDeviceCameraCFrame" },
		{ "RecommendationService", "LogActionEvent", Enum.RecommendationActionType:GetEnumItems()[1], "x", "x" },
		{ "RecommendationService", "LogImpressionEvent", Enum.RecommendationImpressionType:GetEnumItems()[1], "x", "x" },
		{ "SocialService", "CanSendGameInviteAsync", Folder },
		{ "SocialService", "CanSendGameInviteAsync", Folder, 5 },
		{ "SocialService", "GetUpcomingExperienceEventsAsync" },
		{ "SoundService", "PlayLocalSound", Instance.new("Sound") },
		{ "SoundService", "PlayLocalSound", Folder },
		{ "StudioTestService", "AddPlayers", 1 },
		{ "StudioTestService", "CanLeaveTest" },
		{ "StudioTestService", "LeaveTest" },
		{ "TextChatService", "CanUserChatAsync", 5 },
		{ "TextChatService", "CanUsersChatAsync", 5, 6 },
		{ "TextChatService", "CanUsersDirectChatAsync", 5, {} },
		{ "TextChatService", "CanUsersDirectChatAsync", 5, { 6 } },
		{ "TextChatService", "CanUsersDirectChatAsync", 5, table.create(50, 6) },
		{ "TextChatService", "CanUsersDirectChatAsync", 5, table.create(51, 6) },
		{ "UserInputService", "GetDeviceAcceleration" },
		{ "UserInputService", "GetDeviceGravity" },
		{ "UserInputService", "GetDeviceRotation" },
	}
	else {
		{ "AdService", "GetCampaignEligibilityAsync", string.rep("x", 37) },
		{ "AnalyticsService", "GetPlayerSegmentsAsync", Player },
		{ "AssetService", "CreatePlaceAsync", "x", 1 },
		{ "AssetService", "LoadAssetAsync", 1 },
		{ "AssetService", "PromptCreatePlatformContentAsync", Player, Folder, Enum.AssetType.Image },
		{ "AvatarCreationService", "AutoSetupAvatarAsync", Player, {} },
		{ "AvatarCreationService", "PromptCreateAvatarAssetAsync", "x", Player, Folder, Enum.AvatarAssetType:GetEnumItems()[1] },
		{ "AvatarCreationService", "PromptCreateAvatarAsync", "x", Player, Description },
		{ "AvatarCreationService", "PromptCreateMakeupAsync", Player, {} },
		{ "AvatarCreationService", "PromptSelectAvatarGenerationImageAsync", Player },
		{ "AvatarCreationService", "ValidateUGCAccessoryAsync", Player, Folder, Enum.AccessoryType.Hat },
		{ "AvatarCreationService", "ValidateUGCBodyPartAsync", Player, Folder, Enum.BodyPart.Head },
		{ "AvatarCreationService", "ValidateUGCFullBodyAsync", Player, Description },
		{ "BadgeService", "AwardBadge", 1, 1 },
		{ "BadgeService", "AwardBadgeAsync", 1, 1 },
		{ "BadgeService", "IsDisabled", 1 },
		{ "Chat", "CanUserChatAsync", 5 },
		{ "Chat", "CanUsersChatAsync", 5, 6 },
		{ "Chat", "RegisterChatCallback", Enum.ChatCallbackType.OnServerReceivingMessage, Handler },
		{ "ConfigService", "ClearTestingValue", "x" },
		{ "ConfigService", "GetConfigAsync" },
		{ "ConfigService", "GetConfigForPlayerAsync", Player },
		{ "ConfigService", "SetTestingValue", "x", 5 },
		{ "DataModel", "BindToClose", Handler },
		{ "GenerationService", "GenerateMeshAsync", {}, Player, {} },
		{ "GenerationService", "GenerateModelAsync", {}, {} },
		{ "InsertService", "LoadAsset", 1 },
		{ "InsertService", "LoadAssetVersion", 1 },
		{ "InsertService", "loadAsset", 1 },
		{ "MarketplaceService", "BindReceiptHandler", Enum.ReceiptType:GetEnumItems()[1], Handler },
		{ "MarketplaceService", "GetRobloxSubscriptionDetailsAsync", Player },
		{ "MarketplaceService", "PromptRobuxTransferAsync", Player, 5, 5 },
		{ "ModerationService", "BindReviewableContentEventProcessor", 1, Handler },
		{ "ModerationService", "CreateReviewableContentAsync", {} },
		{ "OpenCloudService", "InvokeAsync", "x", "x", {} },
		{ "Players", "BanAsync", {} },
		{ "Players", "GetBanHistoryAsync", 1 },
		{ "Players", "UnbanAsync", {} },
		{ "PolicyService", "CanViewBrandProjectAsync", Player, "x" },
		{ "RecommendationService", "GetRecommendationItemAsync", "x" },
		{ "RecommendationService", "RegisterItemAsync", Player, {} },
		{ "RecommendationService", "UpdateItemAsync", {} },
		{ "SocialService", "CanSendCallInviteAsync", Folder },
		{ "SocialService", "CanSendGameInviteAsync", Folder },
		{ "SocialService", "GetPartyAsync", "x" },
		{ "SocialService", "GetPlayersByPartyId", "x" },
		{ "SocialService", "PromptLinkSharing", Player },
		{ "SocialService", "PromptLinkSharingAsync", Player },
		{ "StudioTestService", "AddPlayers", 1 },
		{ "StudioTestService", "LeaveTest" },
		{ "TeleportService", "GetPlayerPlaceInstanceAsync", 5 },
		{ "TeleportService", "ReserveServer", 5 },
		{ "TeleportService", "ReserveServerAsync", 5 },
		{ "TeleportService", "TeleportAsync", 5, {} },
		{ "TeleportService", "TeleportPartyAsync", 5, {} },
		{ "TeleportService", "TeleportToPrivateServer", 5, "x", {} },
		{ "TextChatService", "CanUserChatAsync", 5 },
		{ "TextChatService", "CanUsersChatAsync", 5, 6 },
		{ "TextChatService", "CanUsersDirectChatAsync", 5, {} },
		{ "TextChatService", "CanUsersDirectChatAsync", 5, { 6 } },
		{ "TextChatService", "CanUsersDirectChatAsync", 5, table.create(50, 6) },
		{ "TextChatService", "CanUsersDirectChatAsync", 5, table.create(51, 6) },
		{ "UserService", "GetUserFromGlobalUserIdAsync", "x" },
	}
for _, Case in Refused do
	local Object = Of(Case[1])
	local Method = Object[Case[2]]
	Say(Case[1] .. "." .. Case[2], Method, Object, table.unpack(Case, 3))
	-- where a thread cannot yield it is refused alike
	table.sort({ 1, 2 }, function()
		local Text = select(2, pcall(Method, Object, table.unpack(Case, 3)))
		local Direct = select(2, pcall(Method, Object, table.unpack(Case, 3)))
		if Text ~= Direct or Text == "thread is not yieldable" then
			print("  unyielding:", Text, Direct)
		end
		return false
	end)
end

-- what comes before a refusal: the casts and a missing argument (last to first), self, and the checks of some methods' own
if Server then
	local Avatar, Groups, Sounds, Teleports = Of("AvatarEditorService"), Of("GroupService"), Of("SoundService"), Of("TeleportService")
	Say("missing", Avatar.GetFavoriteAsync, Avatar, 1)
	Say("cast", Avatar.GetFavoriteAsync, Avatar, {}, Asset)
	Say("self", Avatar.GetOutfitsAsync, workspace)
	Say("no self", Avatar.GetOutfitsAsync)
	Say("description nil", Avatar.PromptSaveAvatar, Avatar, nil, R15)
	Say("description Folder", Avatar.PromptSaveAvatar, Avatar, Folder, R15)
	Say("description nil", Avatar.PromptUpdateOutfit, Avatar, 1, nil, R15)
	Say("description nil", Avatar.PromptCreateOutfit, Avatar, nil, R15)
	Say("description and type", Avatar.PromptCreateOutfit, Avatar, Description, R15, {}, Enum.OutfitType:GetEnumItems()[1])
	Say("nil and type", Avatar.PromptCreateOutfit, Avatar, nil, R15, {}, Enum.OutfitType:GetEnumItems()[1])
	Say("type alone", Avatar.PromptCreateOutfit, Avatar, Description, R15, nil, Enum.OutfitType:GetEnumItems()[1])
	Say("options alone", Avatar.PromptCreateOutfit, Avatar, Description, R15, { a = 1 })
	Say("group 0", Groups.PromptJoinAsync, Groups, 0)
	Say("group -1", Groups.PromptJoinAsync, Groups, -1)
	Say("group text", Groups.PromptJoinAsync, Groups, "5")
	Say("sound nil", Sounds.PlayLocalSound, Sounds, nil)
	Say("sound 5", Sounds.PlayLocalSound, Sounds, 5)
	Say("no sound", Sounds.PlayLocalSound, Sounds)
	Say("player Folder", Teleports.PromptExperienceDetailsAsync, Teleports, Folder, 5)
	for _, Name in { "Play", "Stop" } do
		local Audio = Of("AudioPlayer")
		Say(Name .. " at text", Audio[Name], Audio, "5")
		Say(Name .. " cast", Audio[Name], Audio, {})
	end
else
	local Parties, Teleports, Market, Badges, Config = Of("SocialService"), Of("TeleportService"), Of("MarketplaceService"), Of("BadgeService"), Of("ConfigService")
	Say("missing", Parties.GetPartyAsync, Parties)
	Say("table for a string (yields)", Parties.GetPartyAsync, Parties, {})
	Say("table for a string", Parties.GetPlayersByPartyId, Parties, {})
	Say("self", Parties.GetPartyAsync, workspace, "x")
	Say("player Folder", Parties.PromptLinkSharingAsync, Parties, Folder)
	Say("missing", Teleports.TeleportPartyAsync, Teleports, 5)
	Say("list", Teleports.TeleportPartyAsync, Teleports, 5, { 1 })
	Say("place 0", Teleports.TeleportPartyAsync, Teleports, 0, {})
	Say("missing", Teleports.TeleportToPrivateServer, Teleports, 5, "x")
	Say("table for a string", Teleports.TeleportToPrivateServer, Teleports, 5, {}, {})
	Say("receiver 0", Market.PromptRobuxTransferAsync, Market, Player, 0, 5)
	Say("amount 0", Market.PromptRobuxTransferAsync, Market, Player, 5, 0)
	Say("receiver and amount 0", Market.PromptRobuxTransferAsync, Market, Player, 0, 0)
	Say("receiver -1", Market.PromptRobuxTransferAsync, Market, Player, -1, 5)
	Say("type cast", Market.BindReceiptHandler, Market, {}, Handler)
	Say("missing", Badges.AwardBadgeAsync, Badges, 1)
	Say("missing", Config.SetTestingValue, Config, "x")
	Say("BindToClose nil", game.BindToClose, game, nil)
	Say("BindToClose 5", game.BindToClose, game, 5)
	Say("BindToClose()", game.BindToClose, game)
	Say("ChatCallbackType cast", Of("Chat").RegisterChatCallback, Of("Chat"), "x", Handler)
	Say("server callback by name", Of("Chat").RegisterChatCallback, Of("Chat"), "OnServerReceivingMessage", Handler)
	Say("groups 0", Of("GroupService").PromptJoinAsync, Of("GroupService"), 0)
	Say("description nil", Of("AvatarEditorService").PromptSaveAvatar, Of("AvatarEditorService"), nil, R15)
	Say("description Folder", Of("AvatarEditorService").PromptUpdateOutfit, Of("AvatarEditorService"), 1, Folder, R15)
	Say("description nil", Of("AvatarEditorService").PromptCreateOutfit, Of("AvatarEditorService"), nil, R15)
end

-- called as a script calls it: the text has no position
print(pcall(function()
	if Server then
		game:GetService("AvatarEditorService"):GetOutfitsAsync()
	else
		game:GetService("ConfigService"):GetConfigAsync()
	end
end))

-- Player.HasVerifiedBadge: only what it holds may be written
if Player then
	for _, Case in { { "true", true }, { "false", false }, { "nil" }, { "'x'", "x" }, { "5", 5 }, { "{}", {} }, { "Folder", Folder } } do
		print("HasVerifiedBadge", Case[1], pcall(function()
			Player.HasVerifiedBadge = Case[2]
		end))
	end
	print(Player.HasVerifiedBadge)
end
