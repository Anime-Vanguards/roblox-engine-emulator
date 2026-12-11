-- parity: identity=4
-- The methods a game script may not call, of the classes that have one code at the command bar's identity (4) may call, called with
-- nothing at all: it holds Plugin, LocalUser and PluginOrOpenCloud, and is refused the rest (r-engine: `--identity 4`, lua/capabilities.rs).
local function Answer(Method, ...)
	local Ok, Problem = pcall(Method, ...)
	return if Ok then "ran" else P.err(Problem)
end
-- What a call with nothing at all says, shortly: the capability it lacks, or that it asks for a self
local function Short(Name, Text)
	local Named, Capability = string.match(Text, "^The current thread cannot call '(%w+_?%w*)' %(lacking capability (%w+)%)$")
	if Named == Name then
		return Capability
	elseif Text == `Expected ':' not '.' calling member function {Name}` then
		return "open"
	end
	return Text
end
local function Check(Owner, Make, Names)
	local Made, Object = pcall(Make)
	if not Made then
		print(Owner, "not made", P.err(Object))
		return
	end
	local Groups, Order = {}, {}
	for _, Name in string.split(Names, " ") do
		local Read, Method = pcall(function()
			return (Object :: any)[Name]
		end)
		local Said = if Read and type(Method) == "function" then Short(Name, Answer(Method)) else "no function " .. P.err(Method)
		if not Groups[Said] then
			Groups[Said] = {}
			table.insert(Order, Said)
		end
		table.insert(Groups[Said], Name)
	end
	table.sort(Order)
	for _, Said in Order do
		print(Owner, Said .. ":", table.concat(Groups[Said], " "))
	end
end
local Rows = {
	{ "AnimationClipProvider", function() return game:GetService("AnimationClipProvider") end, "GetAnimationClip GetAnimationClipById GetAnimationNodeDefinition GetAnimationNodeTypes GetAnimationValueNodeDefinition GetAnimationValueNodeTypes GetMemStats ReloadAnimationClipAsync" },
	{ "AnimationRigData", function() return Instance.new("AnimationRigData") end, "Dump GetLabels GetNames GetParents GetPostTransforms GetPreTransforms GetTransforms IsValidR15 IsValidR15Plus LoadFromModel" },
	{ "Animator", function() return Instance.new("Animator") end, "GetPlayingAnimationTracksCoreScript LoadAnimationCoreScript LoadStreamAnimation LoadStreamAnimationForSelfieView_deprecated LoadStreamAnimationV2 StepAnimations StepAnimationsInternal SynchronizeWith" },
	{ "ChangeHistoryService", function() return game:GetService("ChangeHistoryService") end, "FinishRecording GetCanRedo GetCanUndo IsRecordingInProgress Redo ResetWaypoints SetEnabled SetWaypoint TryBeginRecording Undo" },
	{ "ContentProvider", function() return game:GetService("ContentProvider") end, "GetDependencyContentIds GetDetailedFailedRequests GetFailedRequests SetBaseUrl" },
	{ "DataModel", function() return game end, "DefineFastFlag DefineFastInt DefineFastString GetEngineFeature GetFastFlag GetFastInt GetFastString GetJobsInfo GetObjects GetObjectsAllOrNone GetObjectsAsync GetObjectsList GetPioneerRootPlaceId GetPioneerSource GetPlaySessionId HttpGetAsync HttpPostAsync InsertObjectsAndJoinIfLegacyAsync IsContentLoaded IsPioneerApp IsUniverseMetadataLoaded Load OpenLogsFolder OpenScreenshotsFolder OpenVideosFolder SetFastFlagForTesting SetFastIntForTesting SetFastStringForTesting SetFlagVersion SetIsLoaded SetPlaceId SetUniverseId Shutdown getGameTime" },
	{ "Debris", function() return game:GetService("Debris") end, "SetLegacyMaxItems" },
	{ "DigitsRigDescription", function() return Instance.new("DigitsRigDescription") end, "GetJoint GetJointLabels GetTposeAdjustment SetJoint SetTposeAdjustment" },
	{ "GeometryService", function() return game:GetService("GeometryService") end, "CreateBasicMeshPart HashMeshAsync NegateAsync SeparateAsync TranscodeMesh TranscodeModel" },
	{ "GuiService", function() return game:GetService("GuiService") end, "AddCenterDialog AddKey AddSpecialKey BroadcastNotification ClearError CloseStatsBasedOnInputString ForceTenFootInterface GetAutoUIScaleHundredths GetBrickCount GetClosestDialogToPosition GetClosestVisibleDialogToPosition GetEffectiveUIScaleHundredths GetErrorCode GetErrorDetails GetErrorMessage GetErrorType GetGuiIsVisible GetHardwareSafeViewport GetNotificationTypeList GetRawScreenScale GetResolutionScale GetSafeZoneOffsets GetScreenResolution GetUIScaleOptions GetUiMessage InspectPlayerFromUserIdWithCtx IsMemoryTrackerEnabled OnNotificationDisplayed OnNotificationInteraction OpenBrowserWindow OpenNativeOverlay RemoveCenterDialog RemoveKey RemoveSpecialKey SendUIOcclusionMetricsForQueryRegion SetGlobalGuiInset SetHardwareSafeAreaInsets SetMenuIsOpen SetPurchasePromptIsShown SetSafeZoneOffsets SetTopbarInset SetUIScaleMultiplier SetUiMessage ShowStatsBasedOnInputString ToggleFullscreen ToggleGuiIsVisibleForCaptures ToggleGuiIsVisibleIfAllowed" },
	{ "HeapProfilerService", function() return game:GetService("HeapProfilerService") end, "ClientRequestDataAsync ServerRequestDataAsync" },
	{ "HttpService", function() return game:GetService("HttpService") end, "CreateWebStreamClientInternal GetHttpEnabled GetUserAgent JSONDecodeAsync JSONEncodeAsync RequestAccessTokenScopesAsync RequestInternal SetHttpEnabled" },
	{ "HumanoidRigDescription", function() return Instance.new("HumanoidRigDescription") end, "AutoRig GetContainedJointLabels GetJoint GetJointLabels GetJointRangeMax GetJointRangeMin GetJointSize GetR15JointLabels GetR6JointLabels GetTposeAdjustment SetJoint SetJointRangeMax SetJointRangeMin SetJointSize SetTposeAdjustment ShowVolumes" },
	{ "Instance", function() return Instance.new("Accessory") end, "GetDebugId" },
	{ "KeyframeSequenceProvider", function() return game:GetService("KeyframeSequenceProvider") end, "GetKeyframeSequence GetKeyframeSequenceById GetMemStats" },
	{ "MarketplaceService", function() return game:GetService("MarketplaceService") end, "ClearProductInfoCaches GetAvailableSubscriptionProductsAsync GetRobuxBalance GetSubscriptionPurchaseInfoAsync GetUserSubscriptionDetailsInternalAsync IsPurchaseSimulated PerformBulkPurchase PerformCancelSubscription PerformPurchase PerformPurchaseV2 PerformSubscriptionPurchase PerformSubscriptionPurchaseV2 PerformSubscriptionPurchaseV3Async PerformSubscriptionPurchaseWithRobuxAsync PlayerCanMakePurchases PrepareCollectiblesPurchase PromptCollectiblesPurchase PromptNativePurchase PromptNativePurchaseWithContext PromptNativePurchaseWithLocalPlayer PromptNativePurchaseWithLocalPlayerWithPaymentSessionId PromptNativePurchaseWithPaymentSessionId PromptRobloxPurchase PromptThirdPartyPurchase RedeemGamePassFreeTrial RefreshBulkPurchase ReportAssetSale ReportRobuxUpsellStarted SignalAssetTypePurchased SignalCheckPlayerHasRobloxSubscription SignalClientPurchaseSuccess SignalMockPurchasePremium SignalMockPurchaseRobloxSubscription SignalPromptBulkPurchaseFinished SignalPromptBundlePurchaseFinished SignalPromptGamePassPurchaseFinished SignalPromptPremiumPurchaseFinished SignalPromptProductPurchaseFinished SignalPromptPurchaseFinished SignalPromptRobloxSubscriptionPurchaseFinished SignalPromptSubscriptionPurchaseFinished SignalRobuxTransferCompleted SignalServerLuaDialogClosed SignalUserSubscriptionStatusChanged" },
	{ "NotificationService", function() return game:GetService("NotificationService") end, "ActionEnabled ActionTaken CancelAllNotification CancelNotification GetScheduledNotifications ScheduleNotification SubscribeToRccEventNamespace SubscribeToTopic SwitchedToAppShellFeature UnsubscribeFromTopic" },
	{ "PhysicsService", function() return game:GetService("PhysicsService") end, "IkSolve LocalIkSolve" },
	{ "Players", function() return game:GetService("Players") end, "Chat CreateLocalPlayer CreateThumbnailPlayer ReportAbuse ReportAbuseV3 ReportAvatarAbuse ReportChatAbuse ResetLocalPlayer SetChatStyle SetLocalPlayerInfo TeamChat WhisperChat" },
	{ "RunService", function() return game:GetService("RunService") end, "GetControlAndVariantRolloutFlags GetCoreScriptVersion GetPhysicsStepId GetRobloxClientChannel GetRobloxClientIxpEnrolledExperiments GetRobloxGuiFocused GetRobloxVersion GetTotalScriptPlusExecutionTime IsEdit IsTeamCreateViewer IsTeamTest Pause Reset Run Set3dRenderingEnabled SetRobloxGuiFocused Stop getThrottleFramerateEnabled setThrottleFramerateEnabled" },
	{ "Script", function() return Instance.new("Script") end, "GetHash" },
	{ "ScriptContext", function() return game:GetService("ScriptContext") end, "AddCoreScriptLocal CompressLuaApp EnableCoverage GetCoverageStats GetLuauHeapInstanceReferenceReport GetLuauHeapMemoryReport ReportLuaRequireCount SetTimeout" },
	{ "ScriptProfilerService", function() return game:GetService("ScriptProfilerService") end, "ClientRequestData ClientStart ClientStop DeserializeJSON SaveScriptProfilingData ServerRequestData ServerStart ServerStop" },
	{ "Selection", function() return game:GetService("Selection") end, "Add AddFocusCallback ClearTerrainSelectionHack Get Remove Set SetTerrainSelectionHack" },
	{ "SoundService", function() return game:GetService("SoundService") end, "BeginRecording DebugClearDetachedPlaybacks EnableDetachedPlaybackMetadata EndRecording GetAudioApiByDefault GetAudioInstances GetDetachedPlaybackData GetInputDevice GetInputDevices GetListenerWorldCFrame GetOutputDevice GetOutputDevices GetPeakLevel GetRecordingDevices GetSoundMemoryData InsertAsset OpenAttenuationCurveEditor OpenDirectionalCurveEditor SetAudioApiByDefault SetInputDevice SetOutputDevice SetRecordingDevice SetSoundEnabled" },
	{ "StudioTestService", function() return game:GetService("StudioTestService") end, "ExecuteMultiplayerTestAsync ExecutePlayModeAsync ExecuteRunModeAsync" },
	{ "Terrain", function() return workspace.Terrain end, "CanSmoothVoxelsBeUpgraded ConvertToSmooth CreateVoxelBuffer_beta DrawBufferAsync FillBallSlot FillBlockSlot FillCylinderSlot FillRegionSlot FillWedgeSlot GenerateWaterFlowMap GetTerrainWireframe IsMaterialSlotInvalid ReadBufferAsync ReplaceMaterialInTransform ReplaceMaterialInTransformSubregion ReplaceMaterialInTransformSubregionSlot ResetWaterFlowMap SetMaterialInTransform SetMaterialInTransformSubregion SetMaterialInTransformSubregionSlot SmoothRegion SmoothRegionMaterialSlots" },
	{ "TerrainRegion", function() return Instance.new("TerrainRegion") end, "ApplyTransform ApplyTransformSubregion ConvertToSmooth GetRegionWireframe" },
	{ "TestService", function() return game:GetService("TestService") end, "CaptureScreenshotAsync ConvertSlimAcrToObj CreateAndSavePropertySet CreateExtraAssetsFileFromPropertySet FetchExtraAssets FetchTestControlsAsync GetTestControlSchema GetTestControls RegisterTestLegacy RequestValidationAsync ResetTestControl Run RunAsync SetTestControl SignalProfilingCapture SignalProfilingStart SignalProfilingStop StartAudioCaptureAsync StartTestSession StartVideoCaptureAsync StopAudioCaptureAsync StopTestSession StopVideoCaptureAsync TakeSnapshot TranscodePropertySet getTestSessionProviderStats" },
	{ "TextDocument", function() return Instance.new("TextDocument") end, "ReadAsync" },
	{ "VirtualUser", function() return game:GetService("VirtualUser") end, "Button1Down Button1Up Button2Down Button2Up CaptureController ClickButton1 ClickButton2 MoveMouse SetKeyDown SetKeyUp StartRecording StopRecording TypeKey" },
	{ "Workspace", function() return workspace end, "ApplyRecommendedStreamingSettings BreakJoints CalculateJumpDistance CalculateJumpHeight CalculateJumpPower ExperimentalSolverIsEnabled MakeJoints SetAvatarUnificationMode SetMeshPartHeadsAndAccessories SetPhysicsThrottleEnabled ZoomToExtents" },
	{ "WorldRoot", function() return workspace end, "CacheCurrentTerrain ClearCachedTerrain GetAwakeContactNormals GetAwakeContactParts GetAwakeContactPositions GetAwakeRootParts IKMoveTo RaycastCachedTerrain SetInsertPoint Simulate StepPhysics" },
}
for _, Row in Rows do
	Check(Row[1], Row[2], Row[3])
end

print("edit", Answer(function()
	assert(game:GetService("RunService"):IsEdit() == false)
end), "|", Answer(function()
	assert(type(workspace:GetDebugId()) == "string" and workspace:GetDebugId() == workspace:GetDebugId())
end), "|", Answer(function()
	assert(type((game :: any):GetJobsInfo()) == "table")
end))
