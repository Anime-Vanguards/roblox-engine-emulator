-- parity: topbar
-- StarterGui:SetCore on a client running its core scripts: which names take which values, what a refused one logs (the engine's line,
-- without the core script's own place), and what stays to read
local StarterGui = game:GetService("StarterGui")
local GuiService = game:GetService("GuiService")
local LogService = game:GetService("LogService")
local Player = game:GetService("Players").LocalPlayer
local Started = os.clock()
while GuiService.TopbarInset.Min.X == 0 and os.clock() - Started < 60 do
	task.wait()
end
task.wait(1)
local Logged = {}
LogService.MessageOut:Connect(function(Message, Kind)
	local Text = string.match(Message, "^SetCore: Unexpected error while invoking callback: (.*)$")
	if Text then
		table.insert(Logged, "refused: " .. string.gsub(Text, "^CoreGui%.[%w%./]+:%d+: ", ""))
	elseif Kind == Enum.MessageType.MessageWarning and string.find(Message, "must be set to") then
		table.insert(Logged, "warned: " .. string.gsub(Message, "^%[Roblox%]%[[^%]]*%] ", ""))
	end
end)
local function Show(Value)
	if typeof(Value) == "table" then
		local Parts = {}
		for Key, Item in Value do
			table.insert(Parts, `{Key}={Show(Item)}`)
		end
		table.sort(Parts)
		return "{" .. table.concat(Parts, ",") .. "}"
	elseif typeof(Value) == "Instance" then
		return Value.ClassName
	end
	return `{typeof(Value)} {Value}`
end
local function Try(Name, Label, ...)
	local Results = table.pack(pcall(StarterGui.SetCore, StarterGui, Name, ...))
	task.wait()
	task.wait()
	print(`{Name} {Label} | {Results[1]} ({Results.n - 1}) {if Results[1] then "" else P.err(Results[2])} {table.concat(Logged, " / ")}`)
	table.clear(Logged)
end
local Event, Function, Part = Instance.new("BindableEvent"), Instance.new("BindableFunction"), Instance.new("Part")
local Cyclic = {}
Cyclic.Self = Cyclic
-- ChatActive keeps a copy, and gives another at each read
local Given = { 1, 2 }
StarterGui:SetCore("ChatActive", Given)
print("ChatActive at once", Show(StarterGui:GetCore("ChatActive")))
task.defer(function()
	print("ChatActive in the queue", Show(StarterGui:GetCore("ChatActive")))
end)
P.sync()
local First, Second = StarterGui:GetCore("ChatActive"), StarterGui:GetCore("ChatActive")
print("ChatActive", First == Given, First == Second, Show(First))
Given[1] = 9
First[1] = 7
print("after writes", Show(StarterGui:GetCore("ChatActive")))
StarterGui:SetCore("ChatActive", { 5, a = 1 })
P.sync()
print("mixed", Show(StarterGui:GetCore("ChatActive")))
StarterGui:SetCore("ChatActive", { [1.5] = 1, [Part] = 2 })
P.sync()
print("keys", Show(StarterGui:GetCore("ChatActive")))
StarterGui:SetCore("ChatActive", 1)
StarterGui:SetCore("ChatActive", 2)
P.sync()
print("two", Show(StarterGui:GetCore("ChatActive")))
StarterGui:SetCore("ChatActive", true)
local Generic = {
	{ "nil", nil }, { "true", true }, { "5", 5 }, { "text", "x" }, { "{}", {} }, { "array", { 1 } }, { "dict", { a = 1 } }, { "event", Event }, { "player", Player }, { "part", Part }, { "Color3", Color3.new() }, { "item", Enum.Material.Plastic }, { "proxy", newproxy(true) }, { "cyclic", Cyclic }, { "bool keys", { [true] = 1 } }, { "instance keys", { [Part] = 1 } },
}
local Own = {
	SendNotification = { { "Title", { Title = "a" } }, { "Title and Text", { Title = "a", Text = "b" } }, { "numbers", { Title = 1, Text = 2 } }, { "all", { Title = "a", Text = "b", Icon = "", Duration = 0.2, Button1 = "x", Button2 = "y", Callback = Function } }, { "wrong types", { Title = true, Text = Part, Duration = "x", Callback = Event } } },
	ChatMakeSystemMessage = { { "Text", { Text = "a" } }, { "all", { Text = "a", Color = Color3.new(1, 0, 0), Font = Enum.Font.Arial, TextSize = 18 } }, { "wrong types", { Text = 5, Color = "red", TextSize = "x" } } },
	AddAvatarContextMenuOption = { { "name, event", { "a", Event } }, { "event, name", { Event, "a" } }, { "name", { "a" } }, { "name, function", { "a", Function } }, { "number, event", { 5, Event } }, { "more", { "a", Event, 3 } }, { "item", Enum.AvatarContextMenuOption.Friend }, { "empty name", { "", Event } } },
	RemoveAvatarContextMenuOption = { { "item", Enum.AvatarContextMenuOption.Friend }, { "none", "nope" }, { "empty", "" } },
	AvatarContextMenuTheme = { { "Font", { Font = Enum.Font.Arial } }, { "another enum", { Font = Enum.Material.Plastic } }, { "BackgroundTransparency", { BackgroundTransparency = 0.5 } }, { "text", { BackgroundTransparency = "0.5" } }, { "unknown", { Nope = 1 } } },
	CoreGuiChatConnections = { { "ChatWindow", { ChatWindow = {} } }, { "ChatWindow text", { ChatWindow = "x" } }, { "ChatWindow, SetCore", { ChatWindow = {}, SetCore = {} } }, { "ChatWindow, GetCore", { ChatWindow = {}, GetCore = {} } } },
}
for _, Name in {
	"SendNotification", "ChatMakeSystemMessage", "PromptSendFriendRequest", "PromptUnfriend", "PromptBlockPlayer", "PromptUnblockPlayer", "AddAvatarContextMenuOption", "RemoveAvatarContextMenuOption", "AvatarContextMenuTheme", "AvatarContextMenuTarget",
	"ChatWindowSize", "ChatWindowPosition", "ChatBarDisabled", "CoreGuiChatConnections", "TopbarEnabled", "ResetButtonCallback", "DevConsoleVisible", "PointsNotificationsActive", "BadgesNotificationsActive", "AvatarContextMenuEnabled", "VREnableControllerModels", "VRLaserPointerMode",
	"PromptFriend", "VRRotationIntensity", "PlayerBlockedEvent", "GetBlockedUserIds", "SetAvatarContextMenuTheme", "", "5",
} do
	for _, Case in Generic do
		Try(Name, Case[1], Case[2])
	end
	Try(Name, "nothing")
	for _, Case in Own[Name] or {} do
		Try(Name, Case[1], Case[2])
	end
end
for _, Key in {
	"BackgroundImage", "BackgroundTransparency", "BackgroundColor", "BackgroundImageScaleType", "BackgroundImageSliceCenter", "NameTagColor", "NameUnderlineColor", "ButtonFrameColor", "ButtonFrameTransparency", "ButtonColor", "ButtonTransparency", "ButtonHoverColor", "ButtonHoverTransparency", "ButtonUnderlineColor", "ButtonImage",
	"ButtonImageScaleType", "ButtonImageSliceCenter", "ButtonHoverImage", "Font", "TextColor", "TextScale", "LeftScrollImage", "ScrollLeftImage", "ScrollRightImage", "SelectedCharacterIndicator", "Size", "MinSize", "MaxSize", "AspectRatio", "AnchorPoint", "OnScreenPosition", "OffScreenPosition", "TextSize", "Position",
} do
	Try("AvatarContextMenuTheme", Key, { [Key] = true })
end
-- a name is cast, its value before it
for _, Case in { { "no name" }, { "nil name", nil, true }, { "number name", 5, true }, { "nil name, cyclic", nil, Cyclic }, { "unregistered, cyclic", "Nope", Cyclic }, { "unregistered, bool keys", "Nope", { [true] = 1 } } } do
	local Results = table.pack(pcall(StarterGui.SetCore, StarterGui, table.unpack(Case, 2, 3)))
	print(`{Case[1]} | {Results[1]} {P.err(Results[2])}`)
end
-- a notification nobody presses calls nothing
local Invoked = 0
Function.OnInvoke = function()
	Invoked += 1
end
StarterGui:SetCore("SendNotification", { Title = "a", Text = "b", Button1 = "x", Duration = 0.2, Callback = Function })
task.wait(2)
print("callback invoked", Invoked)
-- it does not yield
print("in a sort", pcall(table.sort, { 2, 1 }, function(Left, Right)
	StarterGui:SetCore("SendNotification", {})
	return Left < Right
end))
