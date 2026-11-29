-- parity: topbar
-- StarterGui's GetCore and SetCore on a client running its core scripts: the settings it starts with, what each takes and answers
-- then, and the six player events, a BindableEvent each. (GetBlockedUserIds waits on the web; TopbarEnabled is topbar_inset's.)
local StarterGui = game:GetService("StarterGui")
local GuiService = game:GetService("GuiService")
local Player = game:GetService("Players").LocalPlayer
-- (the core scripts have registered once the bar is there)
local Started = os.clock()
while GuiService.TopbarInset.Min.X == 0 and os.clock() - Started < 60 do
	task.wait()
end
task.wait(1)
local function Show(Value)
	if typeof(Value) == "Instance" then
		return if Value == Player then "the player" else `{Value.ClassName} "{Value.Name}" {Value.Parent}`
	end
	return `{typeof(Value)} {if type(Value) == "table" then "" else Value}`
end
local function Get(Name)
	local Ok, Value = pcall(StarterGui.GetCore, StarterGui, Name)
	return if Ok then Show(Value) else `error {P.err(Value)}`
end
local function Set(Name, Label, ...)
	local Ok, Problem = pcall(StarterGui.SetCore, StarterGui, Name, ...)
	-- (ChatActive reads its value once the deferred queue reaches it: set_core.luau)
	P.sync()
	print(`{Name} {Label} | {Ok} {P.err(Problem)} | {Get(Name)}`)
end
for _, Name in { "ResetButtonCallback", "AvatarContextMenuEnabled", "AvatarContextMenuTarget", "DevConsoleVisible", "ChatActive", "PointsNotificationsActive", "BadgesNotificationsActive", "ChatWindowPosition", "ChatWindowSize", "ChatBarDisabled", "SendNotification", "AvatarContextMenuTheme" } do
	print(`{Name} start | {Get(Name)}`)
end
local Event = Instance.new("BindableEvent")
for _, Name in { "ResetButtonCallback", "AvatarContextMenuEnabled", "AvatarContextMenuTarget", "DevConsoleVisible", "ChatActive", "PointsNotificationsActive", "BadgesNotificationsActive" } do
	for _, From in { false, true } do
		for _, Case in { { "number", 5 }, { "string", "x" }, { "table", {} }, { "event", Event }, { "player", Player }, { "nil", nil } } do
			Set(Name, `from {From}`, From)
			Set(Name, Case[1], Case[2])
		end
		Set(Name, `from {From}`, From)
		Set(Name, "nothing")
	end
end
local Seen = {}
for _, Name in { "PlayerBlockedEvent", "PlayerUnblockedEvent", "PlayerMutedEvent", "PlayerUnmutedEvent", "PlayerFriendedEvent", "PlayerUnfriendedEvent" } do
	local First, Second = StarterGui:GetCore(Name), StarterGui:GetCore(Name)
	local Fired = 0
	First.Event:Connect(function()
		Fired += 1
	end)
	First:Fire(Player)
	P.sync()
	print(`{Name} | {Show(First)} | the same {First == Second} | another's {table.find(Seen, First) ~= nil} | fired {Fired}`)
	table.insert(Seen, First)
end
