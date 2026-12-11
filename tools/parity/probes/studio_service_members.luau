-- parity: identity=4
-- StudioService as Studio's own code sees it at the command bar's identity 4 (Plugin, LocalUser and PluginOrOpenCloud, not
-- RobloxScript), on a playing client and a server: each member Studio's ReflectionService lists for it at every security level,
-- read; each method called with nothing at all (which runs none of them: what a missing self, or the refusal before it, raises);
-- each event connected; and names it does not list.
local StudioService = game:GetService("StudioService")
P.sync()
local function Kind(Value)
	return typeof(Value) .. " " .. (string.gsub(tostring(Value), "0x%x+", "ADDR"))
end
local function Read(Name)
	return Kind(StudioService[Name])
end
print("service: " .. P.try(function()
	return Kind(StudioService), StudioService.Name, StudioService.ClassName
end))
for _, Name in { "ActiveScript", "AlignDraggedObjects", "DraggerSolveConstraints", "HoverInstance", "InstalledPluginData", "PivotSnapToGeometry", "Secrets", "ShowConstraintDetails", "ShowWeldDetails" } do
	print("property " .. Name .. ": " .. P.try(Read, Name))
end
for _, Name in { "AnimationIdSelected", "CopyToClipboard", "GetBadgeConfigureUrl", "GetBadgeUploadUrl", "GetClassIcon", "GetResourceByCategory", "GetStartupAssetId", "GetStartupPluginId", "GetTermsOfUseUrl", "GetUserId", "GizmoRaycast", "HasInternalPermission", "IsPluginInstalled", "IsPluginUpToDate", "OpenInBrowser_DONOTUSE", "SetPluginEnabled", "ShowPublishToRoblox", "UninstallPlugin", "UpdatePluginManagement", "PromptImportFile", "PromptImportFileAsync", "PromptImportFiles", "PromptImportFilesAsync", "TryInstallPlugin" } do
	print("method " .. Name .. ": " .. P.try(Read, Name))
	print("  call: " .. P.try(function()
		return StudioService[Name]()
	end))
end
for _, Name in { "OnImportFromRoblox", "OnOpenGameSettings", "OnOpenManagePackagePlugin", "OnPluginInstalledFromToolbox", "OnPluginInstalledFromWeb", "OnPublishAsPlugin", "OnSaveToRoblox", "PromptTransformPluginCheckEnable", "SaveLocallyAsComplete" } do
	print("event " .. Name .. ": " .. P.try(Read, Name))
	print("  connect: " .. P.try(function()
		local Connection = StudioService[Name]:Connect(function() end)
		Connection:Disconnect()
		return true
	end))
end
for _, Name in { "Nope", "getUserId", "GetUserID" } do
	print("unlisted " .. Name .. ": " .. P.try(Read, Name))
end
