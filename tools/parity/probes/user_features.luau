-- UserSettings():IsUserFeatureEnabled: what it answers for the user features Roblox's player scripts ask (their FlagUtil reads
-- each in a pcall and takes an error as false), for a name it has no flag of, and for a number and nothing. Roblox turns these
-- features remotely, so a later capture may answer otherwise.
P.sync()
for _, Name in {
	"UserAllowAbilityControls", "UserAllowAbilityControlsBonus", "UserClickToMoveSupportAgentCanClimb2", "UserCurrentCameraUpdate2",
	"UserDynamicThumbstickSafeAreaUpdate", "UserExcludeNonCollidableForPathfinding", "UserFixCameraFPError",
	"UserFixOrbitalCameraAzimuth", "UserFixStuckShiftLock", "UserFixVRCameraGamepadReset", "UserFixVRImmersionAutoRotate",
	"UserPSFixCameraControllerReset", "UserPSSinkUnknownTouchEvents", "UserPSTextboxResetCameraInput",
	"UserPlayerConnectionMemoryLeak", "UserPlayerScriptsSupportMicroGamepad", "UserPlayerScriptsSupportTVRemoteKeycodes",
	"UserRaycastUpdateAPI2", "UserVRRecenterOnExternalTeleport", "UserDoStuff", "NotAUserName", "",
} do
	print(Name .. " " .. P.try(function()
		return UserSettings():IsUserFeatureEnabled(Name)
	end))
end
print("number " .. P.try(function()
	return UserSettings():IsUserFeatureEnabled(5)
end))
print("nothing " .. P.try(function()
	return UserSettings():IsUserFeatureEnabled()
end))
print("table " .. P.try(function()
	return UserSettings():IsUserFeatureEnabled({})
end))
print("on the game settings " .. P.try(function()
	return UserSettings().GameSettings:IsUserFeatureEnabled("UserRaycastUpdateAPI2")
end))
