#!/usr/bin/env node
// What every method a game script may call takes and returns: src/lua/method_arguments.rs, written from data/reflection.json (the
// types, the defaults it gives) and the tables below (what it does not say):
//
//   node tools/method-arguments.mjs          write the table
//   node tools/method-arguments.mjs --check  the committed table is exactly what the file and the tables make (fails otherwise)
//
// An entry is (the class that declares the method, its name, its parameters, what it returns). The parameters are words in order, after
// "yields" for a method that yields: an engine type, "Enum.<Enum>", or "Instance:<Class>" / "Object:<Class>" for a parameter of one
// class; a "?" ends the word of a parameter that may be left out. No words: the method takes nothing, or checks its arguments itself
// (OWN_CHECKS). What it returns is one such word, "?" ending that of a value that may be nil, and "" for a method that returns nothing.
// src/lua/arguments.rs reads it and checks an unemulated method's arguments by it, src/lua/stand_ins.rs answers it. After a new dump (or
// a new measurement), run the tool; a method the tables name that the dump no longer has, or a parameter they need not name, fails it.
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const OUT = path.join(ROOT, "src", "lua", "method_arguments.rs");
const dump = JSON.parse(fs.readFileSync(path.join(ROOT, "data", "reflection.json"), "utf8"));

// Parameters a client takes a call without that the dump gives no default and no "?": measured in a 0.747 playing client and its
// server (Roblox, every method reached called with nothing, and parameter by parameter with nil, the ones before it given what no
// cast takes so nothing runs). An Instance's is left out of the call; any other is nil.
const OPTIONAL = {
	"AdService.GetCampaignEligibilityAsync": [2], "AdService.RegisterAdOpportunityAsync": [2], "AdService.ShowRewardedVideoAdAsync": [3],
	"AnalyticsService.FireCustomEvent": [3], "AnalyticsService.FireInGameEconomyEvent": [7, 8], "AnalyticsService.FireLogEvent": [4, 5],
	"AnalyticsService.FirePlayerProgressionEvent": [4, 5, 6], "AssetService.CreateEditableImage": [1], "AssetService.CreateEditableMesh": [1],
	"AssetService.CreateDataModelContentAsync": [2], "AssetService.CreateEditableImageAsync": [2], "AssetService.CreateEditableMeshAsync": [2],
	"AssetService.SavePlaceAsync": [1], "AudioPlayer.Cancel": [1], "AudioPlayer.Play": [1], "AudioPlayer.Stop": [1],
	"AvatarEditorService.PromptCreateOutfit": [4], "BasePart.SetNetworkOwner": [1], "CollectionService.CreateCollection": [2],
	"ContentProvider.PreloadAsync": [2], "DataStoreService.GetDataStore": [3], "EditableImage.DrawImageTransformed": [5],
	"FeatureMatchingService.CreateTable": [3, 4], "GamepadService.EnableGamepadCursor": [1], "GenerationService.GenerateModelAsync": [3],
	"GenerationService.SegmentMeshAsync": [3], "GuiObject.TweenPosition": [6], "GuiObject.TweenSize": [6], "GuiObject.TweenSizeAndPosition": [7],
	"Humanoid.MoveTo": [2], "Humanoid.ApplyAvatarRulesAsync": [1], "Instance.GetStyled": [2], "Instance.SetAttribute": [2],
	"LocalizationService.GetTableEntries": [1], "MarketplaceService.BindReceiptHandler": [3], "MessagingService.PublishAsync": [2], "Model.AddPersistentPlayer": [1],
	"Model.RemovePersistentPlayer": [1], "PlayerViewService.GetDeviceCameraCFrame": [1], "SocialService.PromptGameInvite": [2],
	"SocialService.PromptFeedbackSubmissionAsync": [1], "StarterGui.SetCore": [2], "StyleBase.InsertStyleRule": [2], "StyleQuery.SetCondition": [2],
	"StyleRule.SetDefaultPropertyTransition": [1], "StyleRule.SetProperty": [2], "StyleRule.SetPropertyTransition": [2],
	"TeleportService.Teleport": [2, 3, 4], "TeleportService.TeleportToPlaceInstance": [3, 5, 6], "TeleportService.TeleportToPrivateServer": [5, 6],
	"TeleportService.TeleportToSpawnByName": [3, 4, 5], "TeleportService.TeleportAsync": [3], "TeleportService.TeleportPartyAsync": [3, 4],
	"TestService.Check": [3], "TestService.Checkpoint": [2], "TestService.Error": [2], "TestService.Fail": [2], "TestService.Message": [2],
	"TestService.Require": [3], "TestService.Warn": [3], "Translator.FormatByKey": [2], "TweenService.SmoothDamp": [5, 6],
	"UIGridStyleLayout.SetCustomSortFunction": [1], "UserInputService.CreateVirtualInput": [1], "VideoService.CreateVideoSamplerAsync": [2],
	"WorldRoot.FindPartOnRay": [2], "WorldRoot.FindPartsInRegion3": [2], "WorldRoot.IsRegion3Empty": [2], "WorldRoot.Shapecast": [4],
	"WorldRoot.findPartOnRay": [2], "WorldRoot.findPartsInRegion3": [2], "WrapDeformer.SetCageMeshContent": [2],
	"WrapTarget.CreateTextureInCageSpaceAsync": [2],
};

// The same of methods the simulation could not answer for, or no session reached: optional in Roblox's creator docs (a "?" or a
// default; github.com/Roblox/creator-docs 47ec857, 2026-11-25)
const OPTIONAL_DOCS = {
	"GlobalDataStore.GetAsync": [2], "GlobalDataStore.IncrementAsync": [4], "GlobalDataStore.SetAsync": [4],
};

// Methods that check their arguments their own way, not parameter by parameter (measured likewise: their errors are other words, or
// come in another order, or never). r-engine leaves an unemulated one's arguments unchecked.
const OWN_CHECKS = new Set([
	"AudioEmitter.SetAngleAttenuation", "AudioEmitter.SetDistanceAttenuation", "AudioListener.SetAngleAttenuation",
	"AudioListener.SetDistanceAttenuation", "AudioStreamReader.Peek", "AudioStreamReader.Read", "AudioStreamWriter.Write", "CollectionService.AddTag",
	"CollectionService.GetTags", "CollectionService.HasTag", "CollectionService.RemoveTag", "EditableImage.ReadPixelsBuffer",
	"EditableImage.WritePixelsBuffer", "EditableMesh.BatchAdd", "EditableMesh.BatchGetFaceAttributes", "EditableMesh.BatchGetValues",
	"EditableMesh.BatchGetVertexAttributes", "EditableMesh.BatchGetVertexFaceAttributes", "EditableMesh.BatchRemove",
	"EditableMesh.BatchSetFaceAttributes", "EditableMesh.BatchSetValues", "EditableMesh.BatchSetVertexFaceAttributes", "EditableMesh.GetFaceColors",
	"EditableMesh.GetFaceNormals", "EditableMesh.GetFaceUVs", "EditableMesh.GetFaceVertices", "EditableMesh.GetFacesWithColor",
	"EditableMesh.GetFacesWithNormal", "EditableMesh.GetFacesWithUV", "EditableMesh.GetVertexColors", "EditableMesh.GetVertexFaces",
	"EditableMesh.GetVertexNormals", "EditableMesh.GetVertexUVs", "EditableMesh.GetVerticesWithColor", "EditableMesh.GetVerticesWithNormal",
	"EditableMesh.GetVerticesWithUV", "EditableMesh.SetFaceColors", "EditableMesh.SetFaceNormals", "EditableMesh.SetFaceUVs",
	"EditableMesh.SetFaceVertices", "HttpService.JSONEncode", "Instance.QueryDescendants", "Instance.WaitForChild", "LogService.Error",
	"LogService.GetLogger", "LogService.Info", "LogService.Log", "LogService.Output", "LogService.Warn", "MicroProfilerService.GetDataInRange",
	"MicroProfilerService.ProcessCommand", "ReflectionService.GetClass", "ReflectionService.GetEventsOfClass", "ReflectionService.GetMethodsOfClass",
	"ReflectionService.GetPropertiesOfClass", "ScriptService.ResolveModulePath", "Terrain.ClearVoxelsAsync_beta", "Terrain.IterateVoxelsAsync_beta",
	"Terrain.ModifyVoxelsAsync_beta", "Terrain.ReadVoxelChannels", "Terrain.ReadVoxels", "Terrain.ReadVoxelsAsync_beta", "Terrain.WriteVoxelChannels",
	"Terrain.WriteVoxels", "Terrain.WriteVoxelsAsync_beta", "WorldRoot.GetPartBoundsInBox", "WorldRoot.GetPartBoundsInRadius",
	"WorldRoot.GetPartsInPart",
]);

// Methods that yield though their names do not end with "Async", and one that does not though its does (the creator docs' Yields tag;
// those with an Instance or a string parameter behave so when measured)
const YIELDS = new Set([
	"AnimationClipProvider.GetAnimations", "AssetService.GetAssetIdsForPackage", "AssetService.GetCreatorAssetID", "AssetService.SearchAudio",
	"AvatarEditorService.CheckApplyDefaultClothing", "AvatarEditorService.ConformToAvatarRules", "AvatarEditorService.GetAvatarRules",
	"AvatarEditorService.GetBatchItemDetails", "AvatarEditorService.GetFavorite", "AvatarEditorService.GetInventory",
	"AvatarEditorService.GetItemDetails", "AvatarEditorService.GetOutfitDetails", "AvatarEditorService.GetOutfits",
	"AvatarEditorService.GetRecommendedAssets", "AvatarEditorService.GetRecommendedBundles", "AvatarEditorService.SearchCatalog",
	"BadgeService.AwardBadge", "BadgeService.IsDisabled", "BadgeService.IsLegal", "BadgeService.UserHasBadge", "BindableFunction.Invoke",
	"Chat.FilterStringForBroadcast", "ContextActionService.GetButton", "DataModel.SavePlace", "GamePassService.PlayerHasPass",
	"Humanoid.ApplyDescription", "Humanoid.ApplyDescriptionReset", "Humanoid.PlayEmote", "InsertService.GetBaseCategories", "InsertService.GetBaseSets",
	"InsertService.GetCollection", "InsertService.GetFreeDecals", "InsertService.GetFreeModels", "InsertService.GetUserCategories",
	"InsertService.GetUserSets", "InsertService.LoadAsset", "InsertService.LoadAssetVersion", "InsertService.loadAsset",
	"KeyframeSequenceProvider.GetAnimations", "MarketplaceService.GetProductInfo", "MarketplaceService.PlayerOwnsAsset",
	"MarketplaceService.PlayerOwnsBundle", "Players.CreateHumanoidModelFromDescription", "Players.CreateHumanoidModelFromUserId",
	"Players.GetHumanoidDescriptionFromOutfitId", "Players.GetHumanoidDescriptionFromUserId", "PointsService.AwardPoints",
	"PointsService.GetGamePointBalance", "PointsService.GetPointBalance", "RemoteFunction.InvokeClient", "RemoteFunction.InvokeServer",
	"SocialService.PromptLinkSharing", "StarterGui.GetCore", "TeleportService.ReserveServer",
]);
const PLAIN_ASYNC = new Set(["CaptureService.TakeScreenshotCaptureAsync"]);

// A type's word
const word = ({ engine, instance, enum: item }) => (item ? `Enum.${item}` : instance && instance !== "Instance" && instance !== "Object" ? `${engine}:${instance}` : engine);

const used = new Set();
const entries = [];
for (const entry of dump.classes) {
	for (const method of entry.methods) {
		// (a game script's permits: the dump gives none to a method it may not call)
		if (Array.isArray(method.permits) || !("Call" in method.permits)) continue;
		const key = `${entry.name}.${method.name}`;
		const own = OWN_CHECKS.has(key);
		if (own) used.add(`own ${key}`);
		const named = new Set([OPTIONAL, OPTIONAL_DOCS].flatMap((table) => table[key] ?? []));
		const words = method.parameters.map((parameter, index) => {
			const said = "default" in parameter || String(parameter.type.script).endsWith("?");
			if (named.has(index + 1)) {
				if (said) throw new Error(`${key}: parameter ${index + 1} is optional in the dump; take it off the table`);
				used.add(`${key} ${index + 1}`);
			}
			return word(parameter.type) + (said || named.has(index + 1) ? "?" : "");
		});
		const yields = YIELDS.has(key) || (method.name.endsWith("Async") && !PLAIN_ASYNC.has(key));
		if (YIELDS.has(key)) used.add(`yields ${key}`);
		if (PLAIN_ASYNC.has(key)) used.add(`plain ${key}`);
		const returned = method.returns.engine === "Void" ? "" : word(method.returns) + (String(method.returns.script).endsWith("?") ? "?" : "");
		entries.push([entry.name, method.name, (own ? [] : yields ? ["yields", ...words] : words).join(" "), returned]);
	}
}
const listed = [
	...[OPTIONAL, OPTIONAL_DOCS].flatMap((table) => Object.entries(table).flatMap(([key, list]) => list.map((index) => `${key} ${index}`))),
	...[...OWN_CHECKS].map((key) => `own ${key}`),
	...[...YIELDS].map((key) => `yields ${key}`),
	...[...PLAIN_ASYNC].map((key) => `plain ${key}`),
];
const stale = listed.filter((name) => !used.has(name));
if (stale.length > 0) throw new Error(`method-arguments: not in data/reflection.json: ${stale.join(", ")}`);
entries.sort((a, b) => (a[0] < b[0] ? -1 : a[0] > b[0] ? 1 : a[1] < b[1] ? -1 : a[1] > b[1] ? 1 : 0));
const out = [
	`// Generated by tools/method-arguments.mjs from data/reflection.json (${dump.version}). Do not edit; run the tool.`,
	"//",
	"// (the class that declares the method, the method, its parameters, what it returns: tools/method-arguments.mjs says how to read them)",
	"&[",
	...entries.map((entry) => `    (${entry.map((text) => JSON.stringify(text)).join(", ")}),`),
	"]",
	"",
].join("\n");

if (process.argv.includes("--check")) {
	const committed = fs.existsSync(OUT) ? fs.readFileSync(OUT, "utf8").replace(/\r\n/g, "\n") : "";
	if (committed !== out) {
		console.error("method-arguments: src/lua/method_arguments.rs is not what data/reflection.json and the tables make: run node tools/method-arguments.mjs");
		process.exit(1);
	}
	console.log(`method-arguments: ${entries.length} methods, up to date`);
} else {
	fs.writeFileSync(OUT, out);
	console.log(`method-arguments: wrote ${entries.length} methods`);
}
