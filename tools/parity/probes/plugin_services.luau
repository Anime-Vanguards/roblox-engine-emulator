-- parity: identity=4
-- What Studio's own code in a play session gets of the services Studio keeps for it (issue 78): the command bar's (identity 4: the
-- capture's job; r-engine's harness at --identity 4) and a plugin's (5: a Studio 0.748 playtest's local plugin; r-engine's --identity 5), on one
-- side of a play session. Each route (FindService, FindFirstChild, FindFirstChildOfClass, a listing of the DataModel's children,
-- GetService, an index of the DataModel, FindService again) from the code's own thread, a module chunk it requires, the function that
-- module returns and a thread it spawns; SecurityCapabilities.fromCurrent and the `plugin` global there; what a game script it starts
-- gets of them afterwards, by each route and through an ObjectValue the tooling set; then every service a game script gets nil for, by
-- FindService and GetService.
local RS = game:GetService("ReplicatedStorage")
local IS_SERVER = game:GetService("RunService"):IsServer()
local Holder = game:GetService(if IS_SERVER then "ServerScriptService" else "ReplicatedFirst")
for _, Old in { "PsLog", "PsMod", "PsRef", "PsGame" } do
	local Found = RS:FindFirstChild(Old) or Holder:FindFirstChild(Old)
	if Found then
		Found:Destroy()
	end
end
local LOOKS = [==[
local function clean(Message)
	local Text = string.gsub(tostring(Message), "^.-:%d+: ", "")
	return (string.gsub(Text, ' "[^"]*"', ""))
end
local function looks()
	local Row = {}
	for _, Name in { "CoreGui", "StudioService", "ScriptEditorService" } do
		local function try(F)
			local Ok, Value = pcall(F)
			if Ok then
				return typeof(Value)
			end
			return "error(" .. clean(Value) .. ")"
		end
		local Find = try(function() return game:FindService(Name) end)
		local Child = try(function() return game:FindFirstChild(Name) end)
		local Class = try(function() return game:FindFirstChildOfClass(Name) end)
		local Listed = "unlisted"
		local Ok, Children = pcall(game.GetChildren, game)
		if Ok then
			for _, Each in Children do
				local Named, Class = pcall(function() return Each.ClassName end)
				if Named and Class == Name then
					Listed = "listed"
				end
			end
		else
			Listed = "error(" .. clean(Children) .. ")"
		end
		local Get = try(function() return game:GetService(Name) end)
		local Index = try(function() return game[Name] end)
		local Find2 = try(function() return game:FindService(Name) end)
		table.insert(Row, Name .. "=" .. table.concat({ Find, Child, Class, Listed, Get, Index, Find2 }, "/"))
	end
	return table.concat(Row, " ")
end
local function caps()
	local Ok, Caps = pcall(function() return tostring(SecurityCapabilities.fromCurrent()) end)
	return if Ok then Caps else "error(" .. clean(Caps) .. ")"
end
]==]
local function clean(Message)
	local Text = string.gsub(tostring(Message), "^.-:%d+: ", "")
	return (string.gsub(Text, ' "[^"]*"', ""))
end
local function looks()
	local Row = {}
	for _, Name in { "CoreGui", "StudioService", "ScriptEditorService" } do
		local function try(F)
			local Ok, Value = pcall(F)
			if Ok then
				return typeof(Value)
			end
			return "error(" .. clean(Value) .. ")"
		end
		local Find = try(function() return game:FindService(Name) end)
		local Child = try(function() return game:FindFirstChild(Name) end)
		local Class = try(function() return game:FindFirstChildOfClass(Name) end)
		local Listed = "unlisted"
		local Ok, Children = pcall(game.GetChildren, game)
		if Ok then
			for _, Each in Children do
				local Named, Class = pcall(function() return Each.ClassName end)
				if Named and Class == Name then
					Listed = "listed"
				end
			end
		else
			Listed = "error(" .. clean(Children) .. ")"
		end
		local Get = try(function() return game:GetService(Name) end)
		local Index = try(function() return game[Name] end)
		local Find2 = try(function() return game:FindService(Name) end)
		table.insert(Row, Name .. "=" .. table.concat({ Find, Child, Class, Listed, Get, Index, Find2 }, "/"))
	end
	return table.concat(Row, " ")
end
local function caps()
	local Ok, Caps = pcall(function() return tostring(SecurityCapabilities.fromCurrent()) end)
	return if Ok then Caps else "error(" .. clean(Caps) .. ")"
end
local Log = Instance.new("Folder")
Log.Name = "PsLog"
Log.Parent = RS
local function waitFor(Name)
	local Since = os.clock()
	while Log:GetAttribute(Name) == nil and os.clock() - Since < 8 do
		task.wait()
	end
	return Log:GetAttribute(Name)
end

print("root " .. looks())
print("root plugin " .. typeof(plugin) .. " | caps " .. caps())
task.spawn(function()
	print("spawn " .. looks())
end)
local Mod = Instance.new("ModuleScript")
Mod.Name = "PsMod"
Mod.Source = LOOKS .. [==[
local Log = game:GetService("ReplicatedStorage").PsLog
Log:SetAttribute("ModTop", looks())
Log:SetAttribute("ModTopPlugin", typeof(plugin) .. " | caps " .. caps())
return function()
	return looks()
end
]==]
Mod.Parent = RS
local Ok, Fn = pcall(require, Mod)
print("modtop " .. tostring(Log:GetAttribute("ModTop")))
print("modtop plugin " .. tostring(Log:GetAttribute("ModTopPlugin")))
print("modfn " .. (if Ok then select(2, pcall(Fn)) else "require-error " .. clean(Fn)))

-- a game script the tooling starts, after the tooling has made the services
local Ref = Instance.new("ObjectValue")
Ref.Name = "PsRef"
local Got, Service = pcall(game.GetService, game, "ScriptEditorService")
if Got and typeof(Service) == "Instance" then
	Ref.Value = Service
end
Ref.Parent = RS
local Game = Instance.new(if IS_SERVER then "Script" else "LocalScript")
Game.Name = "PsGame"
Game.Source = LOOKS .. [==[
local RS = game:GetService("ReplicatedStorage")
local Log = RS:WaitForChild("PsLog")
Log:SetAttribute("GameLooks", looks())
Log:SetAttribute("GameCaps", caps())
local Ref = RS:WaitForChild("PsRef").Value
Log:SetAttribute("GameRef", typeof(Ref) .. " " .. (if typeof(Ref) == "Instance" then Ref.ClassName else ""))
if typeof(Ref) == "Instance" then
	local Ok, Message = pcall(function() return Ref.Name end)
	Log:SetAttribute("GameRefName", tostring(Ok) .. " " .. clean(Message))
	local Ok2, Message2 = pcall(function() return Ref:GetEditorSource(RS.PsMod) end)
	Log:SetAttribute("GameRefCall", tostring(Ok2) .. " " .. clean(Message2))
end
Log:SetAttribute("GameDone", true)
]==]
Game.Parent = Holder
waitFor("GameDone")
for _, Name in { "GameLooks", "GameCaps", "GameRef", "GameRefName", "GameRefCall" } do
	print("game " .. Name .. " " .. tostring(Log:GetAttribute(Name)))
end
print("root caps-equal-game " .. tostring(caps() == Log:GetAttribute("GameCaps")))

-- every service a game script gets nil for: by FindService, then GetService
local HIDDEN = {
	"AccountService", "AchievementService", "ActivityHistoryEventService", "AnimatedImageService", "AnimationFromVideoCreatorStudioService", "AnnotationsService",
	"AppAgeSignalsService", "AppLifecycleObserverService", "AppRatingPromptService", "AppStorageService", "AppUpdateService", "AssetCounterService",
	"AssetImportService", "AssetManagerService", "AssetQualityService", "AudioFocusService", "AuroraScriptService", "AuroraService",
	"AvatarChatService", "AvatarImportService", "AvatarSettings", "BackendReplicatedStorage", "BackendServerScriptService", "BackendServerStorage",
	"BranchService", "BugReporterService", "CSGDictionaryService", "CacheableContentProvider", "CallingService", "CalloutService",
	"ChangeHistoryStreamingService", "ClientStorageService", "CloudCRUDService", "CloudClientService", "CloudExecutionService", "ClusterPacketCache",
	"CollaboratorsService", "ConfigureServerService", "ConnectivityService", "ControllerService", "CoreGui", "CorePackages",
	"CoreScriptDebuggingManagerHelper", "CoreScriptSyncService", "CreationDBService", "CrossDMScriptChangeListener", "DebuggablePluginWatcher", "DebuggerConnectionManager",
	"DebuggerManager", "DebuggerUIService", "DeferredAssetManagerService", "DesignFoundationsService", "DeviceDisplayService", "DeviceIdService",
	"DraftsService", "DraggerService", "EditableService", "EditorSourceService", "EventIngestService", "ExampleV2Service",
	"ExperienceAuthService", "ExperienceService", "ExperienceStateCaptureService", "ExperienceStateRecordingService", "ExplorerServiceVisibilityService", "ExternalIdentityService",
	"FaceAnimatorService", "FacialAgeEstimationService", "FacialAnimationRecordingService", "FacialAnimationStreamingServiceV2", "FileManagerService", "FileSyncReplicationService",
	"FlagStandService", "FlyweightService", "FriendsCallingService", "GameDownloaderService", "GongService", "HSRDataContentProvider",
	"HarmonyService", "HeatmapQueryService", "HeatmapService", "HiddenPlayerService", "Hopper", "ILegacyStudioBridge",
	"IXPService", "ImageScreenCaptureService", "InputReplayService", "InstanceFileSyncService", "IntentService", "InternalMessagingService",
	"InternalMessagingServiceVerifier", "InternalSyncService", "LanguageService", "LegacyStudioBridge", "LinkingService", "LiveScriptingService",
	"LiveSyncService", "LocalStorageService", "LodDataService", "LogReporterService", "LoginService", "LuaWebService",
	"LuauExpressionService", "LuauScriptAnalyzerService", "MLModelDeliveryService", "MaterialGenerationService", "MeshContentProvider", "MessageBusService",
	"MetaBreakpointManager", "ModelInfoService", "NonReplicatedCSGDictionaryService", "OmniRecommendationsService", "PackageUIService", "PartyEmulatorService",
	"PerformanceControlService", "PinShortcutService", "PlaceAssetIdsService", "PlaceSettings", "PlaceStatsService", "PlatformCloudStorageService",
	"PlatformFriendsService", "PlatformLibraries", "PlayerEmulatorService", "PlayerHydrationService", "PluginConnectionService", "PluginDebugService",
	"PluginGuiService", "PluginPolicyService", "ProceduralBehaviorSchedulerService", "ProcessInstancePhysicsService", "ProjectService", "RbxAnalyticsService",
	"RemoteCursorService", "RemoteDebuggerServer", "RequestOrchestratorService", "RibbonNotificationService", "RobloxPluginGuiService", "RobloxReplicatedStorage",
	"RobloxServerStorage", "RolloutValidationService", "RomarkRbxAnalyticsService", "RomarkService", "RtMessagingService", "RuntimeContentService",
	"RuntimeScriptService", "SafetyService", "ScriptChangeService", "ScriptCloneWatcher", "ScriptCloneWatcherHelper", "ScriptCommitService",
	"ScriptDebuggerService", "ScriptEditorService", "ScriptRegistrationService", "ScriptScannerService", "SerializationService", "SessionService",
	"SlimAnimationReplicationService", "SlimDebugSettings", "SlimReplicationService", "SlimService", "SmoothVoxelsUpgraderService", "SolidModelContentProvider",
	"SoundShimService", "SpawnerService", "StartPageService", "StopWatchReporter", "StudioAssetService", "StudioCameraService",
	"StudioCaptureService", "StudioData", "StudioDeviceEmulatorService", "StudioDeviceSimulatorService", "StudioPublishService", "StudioScriptDebugEventListener",
	"StudioSdkService", "StudioService", "StudioUserService", "StudioWidgetsService", "SystemThemeService", "TeamCreateData",
	"TeamCreatePublishService", "TeamCreateService", "TelemetryService", "TemporaryCageMeshProvider", "TemporaryScriptService", "TestCoordinatorService",
	"TextureGenerationService", "ThirdPartyUserService", "ToastNotificationService", "TracerService", "TutorialService", "UGCAvatarService",
	"UnvalidatedAssetService", "UserStorageService", "VersionControlService", "WebSocketService", "WebViewService", "WindowProtocolService",
	"WrapContentProvider",
}
local Found, Gets, Errors, Nils = {}, {}, {}, {}
for _, Name in HIDDEN do
	local FoundOk, Before = pcall(game.FindService, game, Name)
	if FoundOk and Before ~= nil then
		table.insert(Found, Name)
	end
	local GetOk, Service = pcall(game.GetService, game, Name)
	if not GetOk then
		table.insert(Errors, Name .. "=" .. clean(Service))
	elseif Service == nil then
		table.insert(Nils, Name)
	else
		table.insert(Gets, Name)
	end
end
print("sweep get " .. #Gets .. " " .. table.concat(Gets, " "))
print("sweep nil " .. #Nils .. " " .. table.concat(Nils, " "))
print("sweep error " .. #Errors .. " " .. table.concat(Errors, " | "))
for _, Made in { Log, Mod, Ref, Game } do
	Made:Destroy()
end
