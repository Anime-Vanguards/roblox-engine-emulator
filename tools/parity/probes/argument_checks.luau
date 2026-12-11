-- How a client checks the arguments of a reflected method before the method does anything, on methods r-engine does not emulate: what each
-- parameter type takes, nil and no argument, the order, what a table's copy raises, what a string parameter warns about, self, and a
-- thread that cannot yield. An accepted value is shown by another parameter's error (the one before it is given what no cast takes), so
-- nothing runs.
local LogService = game:GetService("LogService")
local function Service(Name)
	return game:GetService(Name)
end
local Ads, Analytics, Avatars, Creation, Assets = Service("AdService"), Service("AnalyticsService"), Service("AvatarEditorService"), Service("AvatarCreationService"), Service("AssetService")
local Market, Inserts, Badges, Chat = Service("MarketplaceService"), Service("InsertService"), Service("BadgeService"), Service("Chat")
local Humanoid, Filter, Sensor, Dragger, Part = Instance.new("Humanoid"), Instance.new("AudioFilter"), Instance.new("FluidForceSensor"), Instance.new("Dragger"), Instance.new("Part")
local Warned = {}
local Listener = LogService.MessageOut:Connect(function(Message, Kind)
	if Kind == Enum.MessageType.MessageWarning and string.find(Message, "expects a string", 1, true) then
		table.insert(Warned, (string.split(Message, "\n")[1]))
	end
end)
local function Text(Method, ...)
	local Ok, Message = pcall(Method, ...)
	return if Ok then "ran" else tostring(Message)
end
local Values = {
	{ "nil", function() return nil end },
	{ "true", function() return true end },
	{ "5", function() return 5 end },
	{ "0", function() return 0 end },
	{ "-2.5", function() return -2.5 end },
	{ "nan", function() return 0 / 0 end },
	{ "inf", function() return math.huge end },
	{ "2^40", function() return 2 ^ 40 end },
	{ "'x'", function() return "x" end },
	{ "''", function() return "" end },
	{ "'5'", function() return "5" end },
	{ "'5.5'", function() return "5.5" end },
	{ "' 5 '", function() return " 5 " end },
	{ "'1e2'", function() return "1e2" end },
	{ "'0x10'", function() return "0x10" end },
	{ "'true'", function() return "true" end },
	{ "'False'", function() return "False" end },
	{ "{}", function() return {} end },
	{ "{1}", function() return { 1 } end },
	{ "{a=1}", function() return { a = 1 } end },
	{ "{1,a=1}", function() return { 1, a = 1 } end },
	{ "{nil,1}", function() return { nil, 1 } end },
	{ "{[2]=1}", function() return { [2] = 1 } end },
	{ "{[true]=1}", function() return { [true] = 1 } end },
	{ "{Instance}", function() return { Part } end },
	{ "{print}", function() return { print } end },
	{ "{a=print}", function() return { a = print } end },
	{ "function", function() return print end },
	{ "lfunction", function() return function() end end },
	{ "Instance", function() return Part end },
	{ "Vector3", function() return Vector3.one end },
	{ "Vector2", function() return Vector2.one end },
	{ "CFrame", function() return CFrame.identity end },
	{ "EnumItem", function() return Enum.Material.Wood end },
	{ "Enum", function() return Enum.Material end },
	{ "Enums", function() return Enum end },
	{ "Color3", function() return Color3.new() end },
	{ "BrickColor", function() return BrickColor.new(1) end },
	{ "UDim2", function() return UDim2.new() end },
	{ "UDim", function() return UDim.new() end },
	{ "NumberRange", function() return NumberRange.new(1) end },
	{ "NumberSequence", function() return NumberSequence.new(1) end },
	{ "Rect", function() return Rect.new() end },
	{ "Ray", function() return Ray.new() end },
	{ "Region3", function() return Region3.new(Vector3.zero, Vector3.one) end },
	{ "Vector3int16", function() return Vector3int16.new() end },
	{ "Font", function() return Font.fromEnum(Enum.Font.Arial) end },
	{ "TweenInfo", function() return TweenInfo.new() end },
	{ "Content", function() return Content.fromUri("rbxassetid://1") end },
	{ "RaycastParams", function() return RaycastParams.new() end },
	{ "DateTime", function() return DateTime.now() end },
	{ "SharedTable", function() return SharedTable.new() end },
	{ "Random", function() return Random.new() end },
	{ "buffer", function() return buffer.create(1) end },
	{ "thread", function() return coroutine.create(print) end },
	{ "newproxy", function() return newproxy() end },
	{ "handle", function() return InstanceHandle.new(Part) end },
	{ "signal", function() return Part.Changed end },
}
-- each value as argument `Index` of a call whose other arguments are `Others`; the values grouped by what the call raises
local function Kinds(Label, Object, Name, Index, Others, Skip)
	local Method = Object[Name]
	local Groups, Order = {}, {}
	for _, Entry in Values do
		if Skip and table.find(Skip, Entry[1]) then
			continue
		end
		local Arguments = table.clone(Others)
		Arguments[Index] = Entry[2]()
		table.clear(Warned)
		local Result = Text(Method, Object, table.unpack(Arguments, 1, math.max(Index, Others.n)))
		task.wait()
		if Warned[1] then
			Result ..= " [" .. table.concat(Warned, " / ") .. "]"
		end
		if not Groups[Result] then
			Groups[Result] = {}
			table.insert(Order, Result)
		end
		table.insert(Groups[Result], Entry[1])
	end
	for _, Result in Order do
		print(Label .. ": " .. Result .. " <- " .. table.concat(Groups[Result], "  "))
	end
end
P.sync()
Kinds("int64", Market, "PromptBundlePurchase", 2, { 5, nil, n = 2 })
Kinds("int64 yields", Assets, "CreateAssetVersionAsync", 3, { 5, nil, nil, n = 3 })
Kinds("int", Analytics, "FireInGameEconomyEvent", 5, { 5, "a", Enum.AnalyticsEconomyAction.Spend, nil, nil, "c", n = 6 })
Kinds("int yields", Inserts, "GetFreeDecals", 2, { nil, nil, n = 2 })
Kinds("float", Filter, "GetGainAt", 1, { n = 1 }, { "nan", "inf" })
Kinds("User yields", Market, "CanUsersTransferRobuxAsync", 2, { 5, nil, n = 2 }, { "nil" })
Kinds("bool", Avatars, "PromptSetFavorite", 3, { {}, Enum.AvatarItemType.Asset, nil, n = 3 })
Kinds("enum", Avatars, "PromptSetFavorite", 2, { {}, nil, true, n = 3 })
Kinds("enum yields", Assets, "CreateAssetAsync", 2, { 5, nil, n = 2 })
Kinds("enum of any text", Humanoid, "HasStatus", 1, { n = 1 })
Kinds("string", Ads, "RegisterDisclosureButton", 2, { 5, nil, n = 2 })
Kinds("string yields", Assets, "CreatePlaceAsync", 3, { {}, {}, nil, n = 3 })
Kinds("Array", Market, "BindReceiptHandler", 3, { nil, 5, nil, n = 3 })
Kinds("Array yields", Assets, "ComposeDecalAsync", 2, { 5, nil, n = 2 })
Kinds("Dictionary", Avatars, "PromptCreateOutfit", 3, { 5, {}, nil, n = 3 })
Kinds("Dictionary yields", Creation, "AutoSetupAvatarAsync", 2, { 5, nil, n = 2 })
Kinds("Function", Analytics, "FireEvent", 2, { nil, nil, n = 2 }, { "nil" })
Kinds("Function yields", Creation, "RequestAvatarGenerationSessionAsync", 2, { 5, nil, n = 2 })
Kinds("Object", Avatars, "PromptUpdateOutfit", 2, { {}, nil, Enum.HumanoidRigType.R15, n = 3 })
Kinds("Object yields", Creation, "PromptCreateAvatarAssetAsync", 3, { nil, 5, nil, Enum.AvatarAssetType.Hat, n = 4 }, { "nil" })
Kinds("Object of a class yields", Creation, "PrepareAvatarForPreviewAsync", 1, { n = 1 })
Kinds("Objects", Dragger, "MouseDown", 3, { nil, 5, nil, n = 3 })
Kinds("Objects yields", Part, "UnionAsync", 1, { n = 1 }, { "{}", "{Instance}" })
Kinds("Vector3 yields", Sensor, "EvaluateAsync", 2, { 5, nil, CFrame.identity, n = 3 })
Kinds("CFrame yields", Sensor, "EvaluateAsync", 3, { 5, 5, nil, n = 3 })
Kinds("NumberRange yields", Instance.new("AudioPlayer"), "GetWaveformAsync", 1, { nil, 5, n = 2 }, { "NumberRange", "'x'", "'5'", "'5.5'", "' 5 '", "'1e2'", "'0x10'", "'true'", "'False'" })
Kinds("Font yields", Service("TextService"), "GetTextSizeOffsetAsync", 2, { 5, nil, n = 2 })
Kinds("Region3int16", workspace.Terrain, "AutowedgeCells", 1, { n = 1 })
Kinds("Variant", Analytics, "FireCustomEvent", 3, { nil, nil, nil, n = 3 })
Kinds("Tuple", Chat, "InvokeChatCallback", 2, { 5, nil, n = 2 })
Kinds("more than it takes", Humanoid, "AddCustomStatus", 2, { nil, nil, n = 2 })

-- the text of a number
for _, Value in { "-5", "+5", "5.", ".5", ".", "-", "+", "e5", "5e", "5e+", "inf", "infx", "Infinity", "nanx", "1e400", "0x", "0xg", "0x.8", "0b1", "5 5", "5x", "x5", "\t5", "5\0", "5\0x", "\0", " ", "1_000", "-0x10", "0x1p4", "0x1p", "0x1P-2z", "- 5", "--5", "1,5" } do
	local Shown = string.gsub(Value, "[%z\t]", "?")
	print(`text {Shown}: int {Text(Analytics.FireInGameEconomyEvent, Analytics, 5, "a", Enum.AnalyticsEconomyAction.Spend, nil, Value, "c")}`
		.. ` | float {Text(Filter.GetGainAt, Filter, Value)} | int yields {Text(Inserts.GetFreeDecals, Inserts, nil, Value)}`
		.. ` | int64 {Text(Market.PromptBundlePurchase, Market, 5, Value)}`)
end

-- the text of a datatype
for _, Value in { "1", "1,2", "1;2", "1 2", ",", "1,2,3", "1,2;3", "a,b,c", ",,", "1|2|3", "0,0,0", "0,0,0,0", "{0, 0}, {0, 0}", "0;0;0;0", "#ff0000", "#gg0000", "# ff000", "#fff", "#ff00000", "ff0000", "0xff0000", "Really red", "Arial", "" } do
	print(`text {Value}: Vector3 {Text(Dragger.MouseDown, Dragger, 5, Value, {})} | Vector3int16 {Text(workspace.Terrain.PasteRegion, workspace.Terrain, 5, Value, true)}`
		.. ` | Color3 {Text(workspace.Terrain.SetMaterialColor, workspace.Terrain, "no such item", Value)} | Color3 yields {Text(Creation.PromptCreateMakeupAsync, Creation, 5, 5, Value)}`
		.. ` | UDim2 {Text(Service("ContextActionService").SetPosition, Service("ContextActionService"), nil, Value)} | CFrame {Text(Sensor.EvaluateAsync, Sensor, 5, 5, Value)}`)
end

-- a table's copy
local Cycle = {}
Cycle.Cycle = Cycle
local Tables = {
	{ "key within", { a = { [true] = 1 } } },
	{ "key in a list", { { [true] = 1 } } },
	{ "key beside a list", { 1, [true] = 1 } },
	{ "thread key", { [coroutine.create(print)] = 1 } },
	{ "function key", { [print] = 1 } },
	{ "Instance key", { [Part] = 1 } },
	{ "vector key", { [Vector3.one] = 1 } },
	{ "number keys", { [1.5] = 1, [-1] = 2 } },
	{ "key whose tostring raises", { [setmetatable({}, { __tostring = function() error("no", 0) end })] = 1 } },
	{ "cycle", Cycle },
	{ "metatable", setmetatable({ a = 1 }, { __index = {} }) },
	{ "frozen", table.freeze({ a = 1 }) },
	{ "userdata within", { a = newproxy(), b = coroutine.create(print) } },
}
for _, Entry in Tables do
	print(`copy {Entry[1]}: Variant {Text(Analytics.FireCustomEvent, Analytics, nil, nil, Entry[2])} | Dictionary {Text(Avatars.PromptCreateOutfit, Avatars, 5, {}, Entry[2])}`
		.. ` | Object {Text(Humanoid.EquipTool, Humanoid, Entry[2])} | string {Text(Analytics.FireEvent, Analytics, nil, Entry[2])}`
		.. ` | Tuple {Text(Chat.InvokeChatCallback, Chat, 5, Entry[2])} | Objects {Text(Dragger.MouseDown, Dragger, nil, 5, Entry[2])}`)
end
for _, Depth in { 294, 295, 296, 297, 298, 299, 300 } do
	local Deep = {}
	for _ = 2, Depth do
		Deep = { Deep }
	end
	print(`deep {Depth}: {Text(Analytics.FireCustomEvent, Analytics, nil, nil, Deep)} | {Text(Humanoid.EquipTool, Humanoid, Deep)}`)
end
for _, Depth in { 147, 148, 149, 150 } do
	local Deep = {}
	for _ = 2, Depth do
		Deep = { a = Deep }
	end
	print(`deep dictionary {Depth}: {Text(Analytics.FireCustomEvent, Analytics, nil, nil, Deep)} | {Text(Humanoid.EquipTool, Humanoid, Deep)}`)
end

-- the order: the last first, a string's warning among them, and nothing looked at past the first that fails
local function Ordered(Label, Method, Object, ...)
	table.clear(Warned)
	local Result = Text(Method, Object, ...)
	task.wait()
	print(`order {Label}: {Result} [{table.concat(Warned, " / ")}]`)
end
Ordered("two strings", Analytics.FirePlayerProgressionEvent, Analytics, 5, {}, "no such item")
Ordered("warned then cast", Analytics.FirePlayerProgressionEvent, Analytics, 5, {}, 0)
Ordered("none past the error", Analytics.FireInGameEconomyEvent, Analytics, 5, {}, "x", {}, "x", {})
Ordered("all strings", Analytics.FireInGameEconomyEvent, Analytics, 5, {}, 0, Vector3.one, 1, Part)
Ordered("missing after a warning", Analytics.FireInGameEconomyEvent, Analytics, 5, {}, 0, nil, 1, Part)
Ordered("optional ones left out", Analytics.FireCustomEvent, Analytics, 5, "a")
Ordered("optional ones nil", Analytics.FireCustomEvent, Analytics, 5, "a", nil)
Ordered("past the last", Humanoid.AddAccessory, Humanoid, 5, { [true] = 1 })
Ordered("a tuple's last first", Chat.InvokeChatCallback, Chat, 5, Cycle, { [true] = 1 })

-- nil itself, no argument, and an Instance of another class
for _, Case in { { "EquipTool", Humanoid.EquipTool, Humanoid }, { "OpenShop", Market.OpenShop, Market }, { "GetAudibilityFor", Instance.new("AudioEmitter").GetAudibilityFor, Instance.new("AudioEmitter") } } do
	print(`object {Case[1]}: none {Text(Case[2], Case[3])} | nil {Text(Case[2], Case[3], nil)} | number {Text(Case[2], Case[3], 5)}`)
end
print("object yields: none " .. Text(Creation.PrepareAvatarForPreviewAsync, Creation) .. " | nil " .. Text(Creation.PrepareAvatarForPreviewAsync, Creation, nil)
	.. " | Part " .. Text(Creation.PrepareAvatarForPreviewAsync, Creation, Part))

-- self, checked before the arguments
for _, Case in { { "EquipTool", Humanoid.EquipTool }, { "AwardBadgeAsync", Badges.AwardBadgeAsync }, { "UnequipTools", Humanoid.UnequipTools }, { "GetBodyPartR15", Humanoid.GetBodyPartR15 } } do
	print(`self {Case[1]}: none {Text(Case[2])} | nil {Text(Case[2], nil, 5)} | number {Text(Case[2], 5, 5)} | another class {Text(Case[2], workspace, 5)}`)
end

-- `:` calls, lower-case names, and a thread that cannot yield
print("call none: " .. Text(function() Humanoid:EquipTool() end))
print("call number: " .. Text(function() Humanoid:EquipTool(5) end))
print("call lower: " .. Text(function() Humanoid:equipTool(5) end))
print("call yields: " .. Text(function() Badges:AwardBadgeAsync({}, 1) end))
local function Still(Function)
	return Text(function()
		return setmetatable({}, { __index = function() return Function() end }).x
	end)
end
print("still none: " .. Still(function() return Badges:AwardBadgeAsync() end))
print("still cast: " .. Still(function() return Badges:AwardBadgeAsync({}, 1) end))
print("still list: " .. Still(function() return Inserts:GetFreeDecals() end))
Listener:Disconnect()
