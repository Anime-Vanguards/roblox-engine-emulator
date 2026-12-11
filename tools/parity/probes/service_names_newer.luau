-- GetService and FindService of the names rbx-dom's database 741 lists that its database 700 did not: members' names (hidden
-- ones, Studio settings' and the newer engine's), none a service's. r-engine answers from the names a client knows
-- (Reflection::knows_name), so this holds which of them a 0.747 client knows: nil for a name it knows, a raise for one it
-- does not (service_names.luau measures the rest).
local function Outcome(Method, Name)
	local Ok, Value = pcall(Method, game, Name)
	if not Ok then
		local Text = tostring(Value)
		if Text == "'" .. Name .. "' is not a valid Service name" then
			return "raise"
		end
		return "error " .. P.err(Text)
	elseif Value == nil then
		return "nil"
	end
	return typeof(Value) .. " " .. Value.ClassName
end
for _, Name in {
	"Animation Skeleton Scale", "Animation Skeleton Transparency", "AnimationId0", "AnimationId1", "AnimationId10",
	"AnimationId11", "AnimationId12", "AnimationId13", "AnimationId14", "AnimationId15", "AnimationId2", "AnimationId3",
	"AnimationId4", "AnimationId5", "AnimationId6", "AnimationId7", "AnimationId8", "AnimationId9", "AutoSimulate",
	"CameraAltLeftMouseToRotate", "CameraFrustumRequested", "CameraKeyMoveSmoothing", "CameraMouseMultiplier",
	"CameraRotateShiftFactor", "CameraViewportSize", "CameraZoomToMousePosition", "ChatActionType",
	"CollisionGeomDrawOriginalParts", "CollisionGeomMatchPartTransparency", "CollisionGeomOverlayTransparency",
	"CollisionGeomShowCollidableParts", "CollisionGeomShowCollisionGroup", "CollisionGeomShowQueryableParts",
	"CollisionGeomShowTouchableParts", "CommandBarEnterExec", "CommandBarHistoryLen", "DictationEnabled",
	"DiffuseVersionedAssetId", "DisableVoiceDetection", "DraggerLengthFactor", "DraggerScaleFactor", "DraggerShowAxisTicks",
	"DraggerShowDraggedPoint", "DraggerShowNegativeAxes", "DraggerShowPlanes", "DraggerShowTrackball", "DraggerShowWhileDragging",
	"EchoCancellation", "EditModeActive", "EditableMeshDataHolder", "EmissiveVersionedAssetId", "Enable Client/Server MDI",
	"EnableOvertypeMode", "EnableSkinning", "EnableVoiceVolumeControls", "EnableVolumeCheck", "EntityModelSize", "EntityVisible",
	"ExpandedTerrainResolved", "ForModeration", "ForceNewVersion", "GainControl", "GravityDirection", "HSRContent", "HasFocus",
	"IgnoresTitleBarReservation", "ImageHolder", "ImprovedAnimationConstraint", "InboundNetworkJitterMs",
	"InboundNetworkLossPercent", "InboundNetworkMinDelayMs", "InputLatency", "InternalOverrideFACSData", "IsDefaultTextChannel",
	"IsDehydrated", "IsHiddenMessage", "IsHistorical", "IsImageCaptureEnabled", "IsPioneerBuild", "IsRendering",
	"IsServerDataModelRecorderActive", "Locale", "LocalizedImageContent", "LocalizedTextureContent", "MaximumResolution",
	"MetalnessVersionedAssetId", "ModerationMode", "NeedRegionalFallback", "NextGenerationReplicationAlias", "NoiseSuppression",
	"NormalVersionedAssetId", "OriginalText", "OutboundNetworkJitterMs", "OutboundNetworkLossPercent",
	"OutboundNetworkMinDelayMs", "PCDRequestId", "PendingRequestedTool", "PlatformIntegratedChat", "PlayerModuleStatus",
	"PlayerScriptsUseInputActionSystemAlias", "PrefixTextInternal", "PresetChatVersion", "PresetId", "Properties",
	"ReviewableChangeAddedTextColor", "ReviewableChangeRemovedTextColor", "RewrittenText", "RewrittenTranslation",
	"RoughnessVersionedAssetId", "SerializedOverrides", "ShellPackagesCount", "ShouldUseImageLocalizationTable",
	"Show Animation Skeleton", "Show Animation Skeleton Attachments", "Show Animation Skeleton Axes",
	"Show Animation Skeleton Rotations", "Show Animation Skeleton Text", "SignalBehaviorAlias", "SimulationRate",
	"SkippedInstancesCount", "SlimAnimationSource", "SlimReplicationTimestampSec", "StateSchema", "StreamingAdaptiveRadius",
	"StreamingEnabledAlias", "StreamingEnabledStorage", "StudioPreferredTextSize", "TabKeyboardNavigation",
	"TemporaryCageMeshContent", "TemporaryReferenceMeshContent", "TextContent", "TextInternal", "ThrottleLevel",
	"TranscoderFailureReason", "TranslationInternal", "UIScaleMultiplierHundredths", "UnrestrictedRequireAllowed", "UploadSource",
	"UseBoundingBoxes", "UseDefaultExternalEditor", "UseFixedSimulationAlias", "UseInputSink", "UserIdModeReplicate",
	"VAxisColor", "VersionedAssetId", "ViewportPositionState", "VoiceChatVolume", "VoiceDetectedOverride", "WasRewritten",
	"WatermarkHash", "Wind", "WindDirection", "XAxisColor", "YAxisColor", "ZAxisColor",
} do
	print("'" .. Name .. "' find " .. Outcome(game.FindService, Name) .. " get " .. Outcome(game.GetService, Name))
end
