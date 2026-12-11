-- What a method r-engine does not emulate answers: how many values, of which types, in the call or later, and the ones that wait refused in a
-- thread that cannot yield. The values are a client's own (and r-engine's a zero of the type): the types alone are printed.
local function Reach(Class)
	if Class == "Terrain" then
		return workspace.Terrain
	end
	local Ok, Value = pcall(Instance.new, Class)
	if Ok then
		return Value
	end
	Ok, Value = pcall(game.GetService, game, Class)
	return if Ok then Value else nil
end
local function Types(Results)
	if not Results[1] then
		return "raises " .. tostring(Results[2])
	end
	local Found = {}
	for Index = 2, Results.n do
		local Value = Results[Index]
		table.insert(Found, if typeof(Value) == "Instance" then `{Value.ClassName} {Value.Name} {tostring(Value.Parent)}` elseif typeof(Value) == "EnumItem" then tostring(Value.EnumType) else typeof(Value))
	end
	return `{Results.n - 1} {table.concat(Found, ", ")}`
end
-- (class, the class made for it, its methods with their arguments)
local Answers = {
	{ "AudioAnalyzer", "AudioAnalyzer", { { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" }, { "GetSpectrum" } } },
	{ "AudioChannelMixer", "AudioChannelMixer", { { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" } } },
	{ "AudioChannelSplitter", "AudioChannelSplitter", { { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" } } },
	{ "AudioChorus", "AudioChorus", { { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" } } },
	{ "AudioCompressor", "AudioCompressor", { { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" } } },
	{ "AudioDeviceInput", "AudioDeviceInput", { { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" }, { "GetUserIdAccessList" } } },
	{ "AudioDeviceOutput", "AudioDeviceOutput", { { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" } } },
	{ "AudioDistortion", "AudioDistortion", { { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" } } },
	{ "AudioEcho", "AudioEcho", { { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" } } },
	{ "AudioEmitter", "AudioEmitter", { { "GetAngleAttenuation" }, { "GetConnectedWires", "x" }, { "GetDistanceAttenuation" }, { "GetInputPins" },
		{ "GetInteractingListeners" }, { "GetOutputPins" } } },
	{ "AudioEqualizer", "AudioEqualizer", { { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" } } },
	{ "AudioFader", "AudioFader", { { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" } } },
	{ "AudioFilter", "AudioFilter", { { "GetConnectedWires", "x" }, { "GetGainAt", 1 }, { "GetInputPins" }, { "GetOutputPins" } } },
	{ "AudioFlanger", "AudioFlanger", { { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" } } },
	{ "AudioGate", "AudioGate", { { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" } } },
	{ "AudioLimiter", "AudioLimiter", { { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" } } },
	{ "AudioListener", "AudioListener", { { "GetAngleAttenuation" }, { "GetConnectedWires", "x" }, { "GetDistanceAttenuation" }, { "GetInputPins" },
		{ "GetInteractingEmitters" }, { "GetOutputPins" } } },
	{ "AudioPitchShifter", "AudioPitchShifter", { { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" } } },
	{ "AudioPlayer", "AudioPlayer", { { "Cancel", 1 }, { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" } } },
	{ "AudioRecorder", "AudioRecorder", { { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" }, { "GetTemporaryContent" } } },
	{ "AudioReverb", "AudioReverb", { { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" } } },
	{ "AudioSpeechToText", "AudioSpeechToText", { { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" } } },
	{ "AudioStreamReader", "AudioStreamReader", { { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" } } },
	{ "AudioStreamWriter", "AudioStreamWriter", { { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" } } },
	{ "AudioTextToSpeech", "AudioTextToSpeech", { { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" } } },
	{ "AudioTremolo", "AudioTremolo", { { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" } } },
	{ "AudioWindSynthesizer", "AudioWindSynthesizer", { { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" } } },
	{ "AvatarCreationService", "AvatarCreationService", { { "GetValidationRules" } } },
	{ "AvatarEditorService", "AvatarEditorService", { { "GetAccessoryType", Enum.AvatarAssetType.Hat } } },
	{ "BadgeService", "BadgeService", { { "GetUserBadgesAsync", 1, {} }, { "IsDisabled", 1 }, { "IsLegal", 1 } } },
	{ "BasePart", "CornerWedgePart", { { "GetTouchingParts" } } },
	{ "BodyPosition", "BodyPosition", { { "GetLastForce" }, { "lastForce" } } },
	{ "BodyVelocity", "BodyVelocity", { { "GetLastForce" }, { "lastForce" } } },
	{ "ControlState", "ControlState", { { "GetChangedState", Enum.StateReferenceFrame:GetEnumItems()[1], Enum.StateReferenceFrame:GetEnumItems()[1] },
		{ "GetReplicationWeight" }, { "GetState", Enum.StateReferenceFrame:GetEnumItems()[1] } } },
	{ "DragDetector", "DragDetector", { { "AddConstraintFunction", 1, function() end }, { "GetReferenceFrame" } } },
	{ "HapticService", "HapticService", { { "GetMotor", Enum.UserInputType:GetEnumItems()[1], Enum.VibrationMotor:GetEnumItems()[1] },
		{ "IsMotorSupported", Enum.UserInputType:GetEnumItems()[1], Enum.VibrationMotor:GetEnumItems()[1] },
		{ "IsVibrationSupported", Enum.UserInputType:GetEnumItems()[1] } } },
	{ "Humanoid", "Humanoid", { { "AddCustomStatus", "x" }, { "AddStatus", Enum.Status:GetEnumItems()[1] }, { "GetMoveVelocity" },
		{ "GetRelativeVelocityAtFloor" }, { "GetStatuses" }, { "HasCustomStatus", "x" }, { "HasStatus", Enum.Status:GetEnumItems()[1] },
		{ "RemoveCustomStatus", "x" }, { "RemoveStatus", Enum.Status:GetEnumItems()[1] },
		{ "ReplaceBodyPartR15", Enum.BodyPartR15.Head, Instance.new("Part") } } },
	{ "PointsService", "PointsService", { { "GetAwardablePoints" }, { "GetGamePointBalance", 1 }, { "GetPointBalance", 1 } } },
	{ "ProceduralModel", "ProceduralModel", { { "ForceGeneration" } } },
	{ "RunService", "RunService", { { "GetPredictionStatus", workspace } } },
	{ "SceneAnalysisService", "SceneAnalysisService", { { "GetAnimationMemoryAsync" }, { "GetAudioMemoryAsync" }, { "GetCollisionGeometryMemoryAsync" },
		{ "GetInstanceCompositionAsync" }, { "GetScriptMemoryAsync" }, { "GetTriangleCompositionAsync" }, { "GetUnparentedInstancesAsync" } } },
	{ "ScrollingFrame", "ScrollingFrame", { { "GetScrollVelocity" } } },
	{ "SocialService", "SocialService", { { "PromptFeedbackSubmissionAsync", {} } } },
	{ "SoundService", "SoundService", { { "GetMixerTime" } } },
	{ "StudioTestService", "StudioTestService", { { "GetTestArgs" } } },
	{ "StyleBase", "StyleRule", { { "GetStyleRules" } } },
	{ "StyleQuery", "StyleQuery", { { "GetCondition", "x" }, { "GetConditions" } } },
	{ "StyleRule", "StyleRule", { { "GetDefaultPropertyTransition" }, { "GetProperties" }, { "GetProperty", "x" }, { "GetPropertyTransitions" } } },
	{ "StyleSheet", "StyleSheet", { { "GetDerives" } } },
	{ "TeleportService", "TeleportService", { { "GetArrivingTeleportGui" } } },
	{ "Terrain", "Terrain", { { "AutowedgeCell", 1, 1, 1 }, { "CellCenterToWorld", 1, 1, 1 }, { "CellCornerToWorld", 1, 1, 1 },
		{ "CopyRegion", Region3int16.new(Vector3int16.new(), Vector3int16.new(1, 1, 1)) }, { "WorldToCell", Vector3.one },
		{ "WorldToCellPreferEmpty", Vector3.one }, { "WorldToCellPreferSolid", Vector3.one } } },
	{ "TextService", "TextService", { { "GetTextSizeOffsetAsync", 1, Font.fromEnum(Enum.Font.Arial) } } },
	{ "UIDragDetector", "UIDragDetector", { { "AddConstraintFunction", 1, function() end }, { "GetReferencePosition" }, { "GetReferenceRotation" } } },
	{ "UserInputService", "UserInputService", { { "GetUserCFrame", Enum.UserCFrame.Head },
		{ "IsNavigationGamepad", Enum.UserInputType:GetEnumItems()[1] } } },
	{ "VRService", "VRService", { { "GetTouchpadMode", Enum.VRTouchpad:GetEnumItems()[1] }, { "GetUserCFrame", Enum.UserCFrame:GetEnumItems()[1] },
		{ "GetUserCFrameEnabled", Enum.UserCFrame:GetEnumItems()[1] } } },
	{ "VideoDisplay", "VideoDisplay", { { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" } } },
	{ "VideoPlayer", "VideoPlayer", { { "GetConnectedWires", "x" }, { "GetInputPins" }, { "GetOutputPins" } } },
	{ "Workspace", "Workspace", { { "GetNumAwakeParts" } } },
}
local Waits = {
	{ "AssetService", "AssetService", { { "GetAssetIdsForPackage", 1 }, { "GetAssetIdsForPackageAsync", 1 }, { "GetAudioMetadataAsync", { 1 } },
		{ "GetBundleDetailsAsync", 1 }, { "GetGamePlacesAsync" }, { "GetLatestVersionUriAsync", Content.fromUri("rbxassetid://1") } } },
	{ "AudioTextToSpeech", "AudioTextToSpeech", { { "LoadAsync" } } },
	{ "AvatarEditorService", "AvatarEditorService", { { "GetAvatarRules" }, { "GetAvatarRulesAsync" },
		{ "GetBatchItemDetails", { 1 }, Enum.AvatarItemType.Asset }, { "GetBatchItemDetailsAsync", { 1 }, Enum.AvatarItemType.Asset },
		{ "GetBundlesByAssetIdAsync", 1, 1 }, { "GetHeadShapesAsync" }, { "GetItemDetails", 1, Enum.AvatarItemType:GetEnumItems()[1] },
		{ "GetItemDetailsAsync", 1, Enum.AvatarItemType:GetEnumItems()[1] }, { "GetOutfitDetails", 1 }, { "GetOutfitDetailsAsync", 1 },
		{ "GetRecommendedAssets", Enum.AvatarAssetType:GetEnumItems()[1], 1 }, { "GetRecommendedAssetsAsync", Enum.AvatarAssetType:GetEnumItems()[1], 1 },
		{ "GetRecommendedBundles", 1 }, { "GetRecommendedBundlesAsync", 1 }, { "SearchCatalog", CatalogSearchParams.new() },
		{ "SearchCatalogAsync", CatalogSearchParams.new() } } },
	{ "BadgeService", "BadgeService", { { "CheckUserBadgesAsync", 1, { 1 } }, { "UserHasBadge", 1, 1 } } },
	{ "CaptureService", "CaptureService", { { "CheckUploadCaptureStatusAsync", "x" }, { "StartVideoCaptureAsync", function() end, {} } } },
	{ "GroupService", "GroupService", { { "GetAlliesAsync", 1 }, { "GetEnemiesAsync", 1 } } },
	{ "InsertService", "InsertService", { { "GetFreeDecals", "x", 1 }, { "GetFreeDecalsAsync", "x", 1 }, { "GetFreeModels", "x", 1 },
		{ "GetFreeModelsAsync", "x", 1 }, { "GetLatestAssetVersionAsync", 1 } } },
	{ "MarketplaceService", "MarketplaceService", { { "PlayerOwnsAssetAsync", workspace, 1 } } },
	{ "RecommendationService", "RecommendationService", { { "RemoveItemAsync", "x" } } },
	{ "SceneAnalysisService", "SceneAnalysisService", { { "GetScriptMemoryAsync" } } },
	{ "SocialService", "SocialService", { { "PromptFeedbackSubmissionAsync", {} } } },
	{ "VideoService", "VideoService", { { "CreateVideoSamplerAsync", Content.fromUri("rbxassetid://1"), {} } } },
}
for _, Entry in Answers do
	local Object = Reach(Entry[2])
	for _, Case in Entry[3] do
		local Results, Later = nil, ""
		task.spawn(function()
			Results = table.pack(pcall(Object[Case[1]], Object, table.unpack(Case, 2)))
		end)
		local Until = os.clock() + 5
		while not Results and os.clock() < Until do
			Later = " later"
			task.wait()
		end
		print(`{Entry[1]}.{Case[1]}: {if Results then Types(Results) else "no answer"}{Later}`)
	end
end
-- (a metamethod's thread cannot yield)
for _, Entry in Waits do
	local Object = Reach(Entry[2])
	for _, Case in Entry[3] do
		local Results = nil
		local _ = setmetatable({}, { __index = function()
			Results = table.pack(pcall(Object[Case[1]], Object, table.unpack(Case, 2)))
			return nil
		end }).Key
		print(`{Entry[1]}.{Case[1]} held: {Types(Results)}`)
	end
end
-- each call's own
local Drag, Fader = Instance.new("DragDetector"), Instance.new("AudioFader")
local First, Second = Drag:AddConstraintFunction(1, function() end), Drag:AddConstraintFunction(1, function() end)
print("connections", First == Second, First.Connected, Second.Connected)
First:Disconnect()
print("disconnected", First.Connected, Second.Connected)
print("tables", Fader:GetConnectedWires("Input") == Fader:GetConnectedWires("Input"), #Fader:GetConnectedWires("Input"))
local Region = Region3int16.new(Vector3int16.new(), Vector3int16.new(1, 1, 1))
local One, Other = workspace.Terrain:CopyRegion(Region), workspace.Terrain:CopyRegion(Region)
print("instances", One == Other, One.ClassName, One.Name, One.Parent)
