-- What a property names when it refuses a value: its own type (an Instance property's class, ContentId, Rect2D, ...), an Instance of
-- another class, and the properties a script may not write, by the class of the instance written and the property as it was written.
-- Every Instance, content, Rect, Ray, SecurityCapabilities and TweenInfo property a game script reaches (the ones marked ~ refuse or
-- keep some Instances by rules of their own, which this leaves out), three of each other datatype, and the lower-case ones.
local Rows = {
	{ "AccessoryDescription", "Instance Position Rotation Scale" },
	{ "Accoutrement", "AttachmentPoint" },
	{ "AdGui", "Adornee FallbackImage FallbackImageContent RootLocalizationTable" },
	{ "AdPlacement", "ActivationInstance RewardId RewardImageContent RewardName" },
	{ "AlignOrientation", "Attachment0 Attachment1 CFrame" },
	{ "Animation", "AnimationContent AnimationId" },
	{ "AnimationConstraint", "C0 Part0 Part1" },
	{ "AnimationNodeDefinition", "NodeId" },
	{ "ArcHandles", "Adornee Axes" },
	{ "Atmosphere", "Color Decay" },
	{ "Attachment", "WorldAxis WorldCFrame WorldOrientation WorldPosition WorldSecondaryAxis" },
	{ "AudioDeviceInput", "Player" },
	{ "AudioDeviceOutput", "Player" },
	{ "AudioEmitter", "DistanceAttenuationBounds PositionInstance" },
	{ "AudioEqualizer", "MidRange" },
	{ "AudioGate", "Threshold" },
	{ "AudioListener", "PositionInstance" },
	{ "AudioPlayer", "Asset AudioContent" },
	{ "AudioWindSynthesizer", "PositionInstance" },
	{ "Beam", "Attachment0 Attachment1 Color Texture TextureContent Transparency" },
	{ "BillboardGui", "Adornee ~PlayerToHideFrom Size SizeOffset" },
	{ "BodyAngularVelocity", "maxTorque" },
	{ "BodyColors", "HeadColor LeftArmColor" },
	{ "BodyForce", "force" },
	{ "BodyGyro", "maxTorque" },
	{ "BodyPartDescription", "Instance" },
	{ "BodyPosition", "maxForce" },
	{ "BodyThrust", "force" },
	{ "BodyVelocity", "maxForce" },
	{ "BoxHandleAdornment", "Adornee" },
	{ "BubbleChatMessageProperties", "FontFace" },
	{ "Camera", "~CameraSubject ViewportSize focus" },
	{ "CanvasGroup", "NextSelectionDown NextSelectionLeft NextSelectionRight NextSelectionUp Position SelectionImageObject Size" },
	{ "CharacterMesh", "BaseTextureContent MeshContent OverlayTextureContent" },
	{ "ClickDetector", "CursorIcon CursorIconContent" },
	{ "CompressorSoundEffect", "~SideChain" },
	{ "ControlState", "Owner" },
	{ "ControllerManager", "ActiveController ClimbSensor GroundSensor RootPart" },
	{ "ControllerPartSensor", "SensedPart" },
	{ "CoreGuiConfiguration", "CapturesViewConfiguration PlayerListConfiguration SelfViewConfiguration" },
	{ "CornerWedgePart", "AssemblyRootPart BrickColor Color CurrentPhysicalProperties CustomPhysicalProperties ResizeableFaces brickColor" },
	{ "CustomEventReceiver", "~Source" },
	{ "DataModel", "RunService Workspace lighting workspace" },
	{ "Decal", "ColorMap ColorMapContent EmissiveMaskContent MetalnessMapContent NormalMapContent RoughnessMapContent Texture TextureContent UVOffset" },
	{ "DigitsRigDescription", "Index1 Index2 Index3 Middle1 Middle2 Middle3 Pinky1 Pinky2 Pinky3 Ring1 Ring2 Ring3 Thumb1 Thumb2 Thumb3" },
	{ "DragDetector", "ActivatedCursorIcon ActivatedCursorIconContent ReferenceInstance" },
	{ "FileMesh", "MeshContent MeshId TextureContent TextureId" },
	{ "Flag", "TextureContent TextureId" },
	{ "FlagStand", "formFactor" },
	{ "FloorWire", "From Texture To" },
	{ "Folder", "Capabilities ExplorerIconContent" },
	{ "GetTextBoundsParams", "Font" },
	{ "Glue", "Part0 Part1 part1" },
	{ "GuiService", "SelectedObject TopbarInset" },
	{ "Handles", "Faces" },
	{ "Highlight", "Adornee" },
	{ "Humanoid", "~LeftLeg ~RightLeg RootPart SeatPart ~Torso WalkToPart" },
	{ "HumanoidRigDescription", "Chest HeadBase LeftAnkle LeftClavicle LeftElbow LeftHip LeftKnee LeftShoulder LeftToeBase LeftWrist Neck RightAnkle RightClavicle RightElbow RightHip RightKnee RightShoulder RightToeBase RightWrist Root Spine Waist" },
	{ "IKControl", "ChainRoot EndEffector Pole Target" },
	{ "ImageButton", "HoverHapticEffect HoverImage HoverImageContent Image ImageContent PressHapticEffect PressedImage PressedImageContent SliceCenter" },
	{ "ImageHandleAdornment", "Image ImageContent" },
	{ "ImageLabel", "Image ImageContent SliceCenter" },
	{ "InputAction", "PreferredBinding" },
	{ "InputActionLabel", "FontFace InputAction ResolvedImageContent" },
	{ "InputBinding", "DisplayImage UIButton UIModifier" },
	{ "LocalScript", "LinkedSource" },
	{ "LocalizationTable", "DevelopmentLanguage Root" },
	{ "MakeupDescription", "Instance" },
	{ "MaterialVariant", "CustomPhysicalProperties" },
	{ "MeshPart", "HasJointOffset HasSkinnedMesh JointOffset MeshContent MeshId TextureContent TextureID" },
	{ "Model", "ExplorerIconContent PrimaryPart" },
	{ "ModuleScript", "LinkedSource" },
	{ "NoCollisionConstraint", "Part0 Part1" },
	{ "ObjectValue", "Value" },
	{ "Pants", "PantsTemplate PantsTemplateContent" },
	{ "ParticleEmitter", "Color Size Squash Texture TextureContent" },
	{ "ParticleEmitter2D", "Color TextureContent" },
	{ "PathfindingLink", "Attachment0 Attachment1" },
	{ "Players", "LocalPlayer localPlayer" },
	{ "ProceduralModel", "Generator" },
	{ "ProximityPrompt", "RootLocalizationTable" },
	{ "RayValue", "Value" },
	{ "RocketPropulsion", "Target" },
	{ "ScrollingFrame", "BottomImage BottomImageContent MidImage MidImageContent TopImage TopImageContent" },
	{ "Seat", "Occupant" },
	{ "SelectionBox", "Adornee" },
	{ "SelectionPartLasso", "Humanoid Part" },
	{ "Shirt", "ShirtTemplate ShirtTemplateContent" },
	{ "ShirtGraphic", "Graphic TextureContent" },
	{ "SkateboardPlatform", "Controller ControllingHumanoid" },
	{ "Sky", "MoonTextureContent MoonTextureId SkyboxBackContent SkyboxBk SkyboxDn SkyboxDownContent SkyboxFrontContent SkyboxFt SkyboxLeftContent SkyboxLf SkyboxRightContent SkyboxRt SkyboxUp SkyboxUpContent SunTextureContent SunTextureId" },
	{ "Sound", "AudioContent SoundGroup SoundId" },
	{ "SoundService", "~ListenerObject" },
	{ "StarterPlayer", "PlaceAvatarRules" },
	{ "StateMachineTransitionDefinition", "From To" },
	{ "StyleDerive", "StyleSheet" },
	{ "StyleLink", "StyleSheet" },
	{ "SurfaceAppearance", "ColorMapContent EmissiveMaskContent MetalnessMapContent NormalMapContent RoughnessMapContent" },
	{ "Terrain", "MaxExtents" },
	{ "TextChannel", "DirectChatRequester" },
	{ "TextChannelWindow", "Target" },
	{ "Trail", "Attachment0 Attachment1 Texture TextureContent" },
	{ "Tween", "Instance TweenInfo" },
	{ "UICorner", "BottomLeftRadius BottomRightRadius CornerRadius" },
	{ "UIDragDetector", "ActivatedCursorIcon ActivatedCursorIconContent BoundingUI CursorIcon CursorIconContent ReferenceUIInstance" },
	{ "UIPageLayout", "CurrentPage" },
	{ "UserInputService", "MouseIcon MouseIconContent" },
	{ "VehicleSeat", "Occupant" },
	{ "VelocityMotor", "Hole" },
	{ "VideoFrame", "Video VideoContent" },
	{ "VideoPlayer", "VideoContent" },
	{ "ViewportFrame", "CurrentCamera" },
	{ "WeldConstraint", "Part0 Part1" },
	{ "Wire", "~SourceInstance ~TargetInstance" },
	{ "Workspace", "CurrentCamera Terrain" },
	{ "WrapDeformer", "CageMeshContent CageMeshId" },
	{ "WrapLayer", "ReferenceMeshContent ReferenceMeshId RotateScaleDeformationMap ScaleOnlyDeformationMap" },
	{ "WrapTextureTransfer", "ReferenceCageMeshContent" },
}
-- a player's, on a client
local PlayerRows = {
	{ "Mouse", "Icon IconContent Target TargetFilter UnitRay hit target" },
	{ "Player", "Character ~ReplicationFocus RespawnLocation Team" },
	{ "PlayerGui", "SelectionImageObject" },
}
local Player = game:GetService("Players").LocalPlayer
local Special = {
	DataModel = function() return game end,
	Workspace = function() return workspace end,
	Terrain = function() return workspace.Terrain end,
	Player = function() return Player end,
	PlayerGui = function() return Player:WaitForChild("PlayerGui") end,
	Mouse = function() return Player:GetMouse() end,
	Tween = function() return game:GetService("TweenService"):Create(Instance.new("Part"), TweenInfo.new(1), {}) end,
}
local function Make(Class)
	if Special[Class] then
		return Special[Class]()
	end
	local Ok, Made = pcall(Instance.new, Class)
	return if Ok then Made else game:GetService(Class)
end
local Values = {
	{ "table", {} }, { "number", 5 }, { "string", "x" }, { "boolean", true }, { "function", function() end }, { "Vector3", Vector3.one }, { "CFrame", CFrame.identity }, { "Content", Content.none },
	{ "EnumItem", Enum.Material.Wood }, { "Folder", Instance.new("Folder") }, { "Part", Instance.new("Part") }, { "nil", nil },
}
local function Write(Class, Property, Own)
	local Object = Make(Class)
	local Groups, Order = {}, {}
	for Index = 1, #Values do
		local Name, Value = Values[Index][1], Values[Index][2]
		if (Name == "Folder" or Name == "Part" or Name == "nil") and (Own or (Property == "Character" and Name == "nil")) then
			continue
		end
		local Ok, Message = pcall(function()
			Object[Property] = Value
		end)
		local Result = "taken"
		if not Ok then
			Result = P.err(Message)
			local Expected, Got = string.match(Result, "^Unable to assign property " .. Property .. "%. (.+) expected, got (.+)$")
			if Expected and Got == typeof(Value) then
				Result = Expected
			end
		end
		if not Groups[Result] then
			Groups[Result] = {}
			table.insert(Order, Result)
		end
		table.insert(Groups[Result], Name)
	end
	local Out = {}
	for _, Result in Order do
		table.insert(Out, Result .. " <- " .. table.concat(Groups[Result], " "))
	end
	print(Class .. "." .. Property .. " | " .. table.concat(Out, " | "))
end
for _, List in { Rows, if Player then PlayerRows else {} } do
	for _, Row in List do
		for Word in string.gmatch(Row[2], "%S+") do
			local Own = string.sub(Word, 1, 1) == "~"
			Write(Row[1], if Own then string.sub(Word, 2) else Word, Own)
		end
		task.wait()
	end
end
-- a refused write fires nothing and leaves the value
local Beam = Instance.new("Beam")
local Attachment = Instance.new("Attachment")
Beam.Attachment0 = Attachment
Beam.Texture = "rbxassetid://5"
P.sync()
local Fired = {}
Beam.Changed:Connect(function(Property)
	table.insert(Fired, Property)
end)
for _, Case in {
	{ "Attachment0 Folder", function() (Beam :: any).Attachment0 = Instance.new("Folder") end },
	{ "Attachment0 table", function() (Beam :: any).Attachment0 = {} end },
	{ "Attachment0 DataModel", function() (Beam :: any).Attachment0 = game end },
	{ "Texture Content", function() (Beam :: any).Texture = Content.fromUri("rbxassetid://6") end },
	{ "TextureContent string", function() (Beam :: any).TextureContent = "rbxassetid://6" end },
	{ "TextureContent nil", function() (Beam :: any).TextureContent = nil end },
} do
	print(Case[1], P.try(Case[2]))
end
task.wait()
print("after", Beam.Attachment0 == Attachment, Beam.Texture, Beam.TextureContent.Uri, "fired", table.concat(Fired, " "))
local Bone = Instance.new("Bone")
local Dead = Instance.new("Folder")
Dead:Destroy()
print("derived class", P.try(function() Beam.Attachment0 = Bone end), Beam.Attachment0 == Bone, "destroyed", P.try(function() (Beam :: any).Attachment1 = Dead end), P.try(function() Bone:Destroy() Beam.Attachment1 = Bone end), Beam.Attachment1 == Bone)
-- an EditableImage an ImageLabel shows stays after a refused write
local Label = Instance.new("ImageLabel")
local Image = game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(2, 2) })
Label.ImageContent = Content.fromObject(Image)
print("image", P.try(function() (Label :: any).Image = {} end), P.try(function() (Label :: any).ImageContent = "x" end), P.try(function() (Label :: any).Image = Content.none end), Label.ImageContent.Object == Image)
