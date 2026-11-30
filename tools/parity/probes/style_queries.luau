-- StyleQuery: a container query. A StyleQuery that is a child of a GuiBase2d is active while all its conditions hold
-- (MinSize <= the parent's AbsoluteSize < MaxSize on each axis, AspectRatioRange min <= X/Y < max, and the device's
-- PreferredInput, PreferredTextSize, ReducedMotionEnabled and ViewportDisplaySize equal to the condition's); then its
-- parent matches "@<query name>". A condition of another type or name is ignored. A query anywhere else is never active.
-- IsActive follows at the style pass after a change of the conditions, the name or the parent's size; the styles the
-- query gates follow at the pass after that (a frame later).
local Players = game:GetService("Players")
local LP = Players.LocalPlayer
local Root = if LP then LP:WaitForChild("PlayerGui") else workspace
local Gui = Instance.new("ScreenGui")
Gui.Name = "G"
local Sheet = Instance.new("StyleSheet")
Sheet.Parent = Gui
local Link = Instance.new("StyleLink")
Link.StyleSheet = Sheet
Link.Parent = Gui
local Sentinel = Instance.new("Frame")
Sentinel.Name = "Sentinel"
Sentinel.Parent = Gui
local SentinelSheet = Instance.new("StyleSheet")
SentinelSheet.Parent = Sentinel
local SentinelLink = Instance.new("StyleLink")
SentinelLink.StyleSheet = SentinelSheet
SentinelLink.Parent = Sentinel
local SentinelRule = Instance.new("StyleRule")
SentinelRule.Selector = "#Sentinel"
SentinelRule.Parent = SentinelSheet
local Tick = 0
local function Settle()
	Tick += 1
	SentinelRule:SetProperty("LayoutOrder", Tick)
	local Frames = 0
	repeat
		task.wait()
		Frames += 1
	until Sentinel:GetStyled("LayoutOrder") == Tick or Frames > 30
end
local F = Instance.new("Frame")
F.Name = "F"
F.Size = UDim2.fromOffset(100, 50)
F.Parent = Gui
local L = Instance.new("TextLabel")
L.Name = "L"
L.Parent = F
Gui.Parent = Root
local function Show(V)
	local T = typeof(V)
	if T == "number" then return P.num(V) end
	if T == "table" then
		local Keys = {}
		for K, X in V do table.insert(Keys, tostring(K) .. "=" .. Show(X)) end
		table.sort(Keys)
		return "{" .. table.concat(Keys, ",") .. "}"
	end
	return T .. ":" .. tostring(V)
end
-- the condition API
local Q = Instance.new("StyleQuery")
print("fresh", Show(Q:GetConditions()), Q.IsActive)
for _, Case in {
	{ "MinSize", Vector2.new(10, 20) }, { "MaxSize", Vector2.new(5000, 6000) }, { "AspectRatioRange", NumberRange.new(0.5, 2) },
	{ "PreferredInput", Enum.PreferredInput.KeyboardAndMouse }, { "PreferredTextSize", Enum.PreferredTextSize.Medium },
	{ "ReducedMotionEnabled", false }, { "ViewportDisplaySize", Enum.DisplaySize.Medium }, { "Nope", 1 }, { "minsize", Vector2.new(1, 1) },
	{ "MinSize", 5 }, { "MinSize", "x" }, { "PreferredInput", "Touch" }, { "MinSize", nil },
} do
	print("set", Case[1], Show(Case[2]), P.try(function() Q:SetCondition(Case[1], Case[2]) end), "| get", P.try(function() return Show(Q:GetCondition(Case[1])) end))
end
print("all", Show(Q:GetConditions()))
print("setconditions", P.try(function() Q:SetConditions({ MinSize = Vector2.new(1, 1) }) end), Show(Q:GetConditions()))
print("setconditions errors", P.try(function() Q:SetConditions(5 :: any) end), P.try(function() Q:SetConditions({ [1] = 2 } :: any) end), P.try(function() Q:SetCondition(nil :: any, 1) end))
print("getconditions is a copy", P.try(function()
	local T = Q:GetConditions()
	T.MinSize = Vector2.new(9, 9)
	return Show(Q:GetCondition("MinSize"))
end))
Q:Destroy()
-- container queries
local function Rule(Selector, Value)
	local R = Instance.new("StyleRule")
	R.Selector = Selector
	R:SetProperty("BackgroundTransparency", Value)
	R.Parent = Sheet
	return R
end
Rule("@Small", 0.25)
Rule("@Small > TextLabel", 0.5)
Rule("@Wide", 0.75)
-- at the pass that takes a change IsActive follows, and the styles a query gates a pass later
local function Report(Label, Query)
	Settle()
	local Active, AtPass = Query and Query.IsActive, P.num(F:GetStyled("BackgroundTransparency")) .. " " .. P.num(L:GetStyled("BackgroundTransparency"))
	task.wait()
	print(Label, "| active", Active, "| F L at the pass", AtPass, "| a frame later", P.num(F:GetStyled("BackgroundTransparency")), P.num(L:GetStyled("BackgroundTransparency")),
		"active", Query and Query.IsActive)
end
Report("no query")
for _, Where in { "F", "L", "Gui", "Sheet", "Link", "Rule" } do
	local Q2 = Instance.new("StyleQuery")
	Q2.Name = "Small"
	Q2:SetCondition("MaxSize", Vector2.new(200, 200))
	Q2.Parent = ({ F = F, L = L, Gui = Gui, Sheet = Sheet, Link = Link, Rule = Sheet:GetStyleRules()[1] })[Where]
	Report("Small max 200 in " .. Where, Q2)
	Q2:SetCondition("MaxSize", Vector2.new(50, 50))
	Report("Small max 50 in " .. Where, Q2)
	Q2:SetConditions({})
	Report("Small no conditions in " .. Where, Q2)
	Q2:Destroy()
end
local Wide = Instance.new("StyleQuery")
Wide.Name = "Wide"
Wide.Parent = F
for _, Case in {
	{ "min 150, F 100x50", { MinSize = Vector2.new(150, 0) }, UDim2.fromOffset(100, 50) },
	{ "min 150, F 160x50", { MinSize = Vector2.new(150, 0) }, UDim2.fromOffset(160, 50) },
	{ "min 150, F 150x50", { MinSize = Vector2.new(150, 0) }, UDim2.fromOffset(150, 50) },
	{ "min 100x50, F 100x50", { MinSize = Vector2.new(100, 50) }, UDim2.fromOffset(100, 50) },
	{ "min 100x51, F 100x50", { MinSize = Vector2.new(100, 51) }, UDim2.fromOffset(100, 50) },
	{ "max 100x50, F 100x50", { MaxSize = Vector2.new(100, 50) }, UDim2.fromOffset(100, 50) },
	{ "max 101x51, F 100x50", { MaxSize = Vector2.new(101, 51) }, UDim2.fromOffset(100, 50) },
	{ "max 101x50, F 100x50", { MaxSize = Vector2.new(101, 50) }, UDim2.fromOffset(100, 50) },
	{ "max 100.5x50.5, F 100x50", { MaxSize = Vector2.new(100.5, 50.5) }, UDim2.fromOffset(100, 50) },
	{ "min 0 max 0", { MinSize = Vector2.zero, MaxSize = Vector2.zero }, UDim2.fromOffset(100, 50) },
	{ "aspect 2.5-4, F 150x50", { AspectRatioRange = NumberRange.new(2.5, 4) }, UDim2.fromOffset(150, 50) },
	{ "aspect 2.5-4, F 100x50", { AspectRatioRange = NumberRange.new(2.5, 4) }, UDim2.fromOffset(100, 50) },
	{ "aspect 2-3, F 100x50", { AspectRatioRange = NumberRange.new(2, 3) }, UDim2.fromOffset(100, 50) },
	{ "aspect 1-2, F 100x50", { AspectRatioRange = NumberRange.new(1, 2) }, UDim2.fromOffset(100, 50) },
	{ "aspect 2-2, F 100x50", { AspectRatioRange = NumberRange.new(2, 2) }, UDim2.fromOffset(100, 50) },
	{ "aspect 0-1, F 100x0", { AspectRatioRange = NumberRange.new(0, 1) }, UDim2.fromOffset(100, 0) },
	{ "aspect 0-1e9, F 100x0", { AspectRatioRange = NumberRange.new(0, 1e9) }, UDim2.fromOffset(100, 0) },
	{ "aspect 0-1, F 0x0", { AspectRatioRange = NumberRange.new(0, 1) }, UDim2.fromOffset(0, 0) },
	{ "input KeyboardAndMouse", { PreferredInput = Enum.PreferredInput.KeyboardAndMouse }, UDim2.fromOffset(100, 50) },
	{ "input Touch", { PreferredInput = Enum.PreferredInput.Touch }, UDim2.fromOffset(100, 50) },
	{ "input Gamepad", { PreferredInput = Enum.PreferredInput.Gamepad }, UDim2.fromOffset(100, 50) },
	{ "display Small", { ViewportDisplaySize = Enum.DisplaySize.Small }, UDim2.fromOffset(100, 50) },
	{ "display Medium", { ViewportDisplaySize = Enum.DisplaySize.Medium }, UDim2.fromOffset(100, 50) },
	{ "text Medium", { PreferredTextSize = Enum.PreferredTextSize.Medium }, UDim2.fromOffset(100, 50) },
	{ "text Large", { PreferredTextSize = Enum.PreferredTextSize.Large }, UDim2.fromOffset(100, 50) },
	{ "reduced false", { ReducedMotionEnabled = false }, UDim2.fromOffset(100, 50) },
	{ "reduced true", { ReducedMotionEnabled = true }, UDim2.fromOffset(100, 50) },
	{ "two conditions, one fails", { MinSize = Vector2.new(10, 10), ReducedMotionEnabled = true }, UDim2.fromOffset(100, 50) },
	{ "MinSize a string", { MinSize = "x" }, UDim2.fromOffset(100, 50) },
	{ "MinSize a number", { MinSize = 500 }, UDim2.fromOffset(100, 50) },
	{ "PreferredInput a string", { PreferredInput = "Touch" }, UDim2.fromOffset(100, 50) },
	{ "PreferredInput another enum", { PreferredInput = Enum.DisplaySize.Small }, UDim2.fromOffset(100, 50) },
	{ "an unknown condition", { Nope = 1 }, UDim2.fromOffset(100, 50) },
} do
	Wide:SetConditions(Case[2])
	F.Size = Case[3]
	Report("Wide " .. Case[1], Wide)
end
print("device", tostring(game:GetService("UserInputService").PreferredInput), tostring(game:GetService("GuiService").PreferredTextSize),
	tostring(game:GetService("GuiService").ReducedMotionEnabled), tostring(game:GetService("GuiService").ViewportDisplaySize))
Wide:SetConditions({ MinSize = Vector2.new(10, 10) })
F.Size = UDim2.fromOffset(100, 50)
Wide.Name = "Other"
Report("renamed Other", Wide)
Wide.Name = "Wide"
Report("renamed Wide", Wide)
-- the scale of a size: a UIScale, a scale size
local Scale = Instance.new("UIScale")
Scale.Scale = 2
Scale.Parent = F
Wide:SetConditions({ MinSize = Vector2.new(150, 0) })
Report("min 150, F 100x50 under UIScale 2", Wide)
print("  F under UIScale 2", tostring(F.AbsoluteSize))
Scale:Destroy()
F.Size = UDim2.fromScale(0.5, 0.5)
Wide:SetConditions({ MinSize = Gui.AbsoluteSize / 2 })
Report("min half the gui, F scale 0.5", Wide)
-- selectors with queries
Wide:SetConditions({})
Rule("Frame@Wide > TextLabel", 0.125)
Rule("@Wide:Idle", 0.375)
Report("Frame@Wide > TextLabel, @Wide:Idle", Wide)
Gui:Destroy()
