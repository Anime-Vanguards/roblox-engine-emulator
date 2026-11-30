-- What a rule's values do. SetProperty and SetProperties take any name and any value they can hold (an Instance or a table
-- is dropped with a warning) and never cast; the cast happens at the style pass, where a value that does not cast warns
-- "Failed to apply StyleRule property '<p>' from '<rule name>': <cast error>" (at every pass that applies the rule) and the
-- next rule down applies instead. Casts: a number's text to a number, a bool to 0/1, a number to a bool, a number or bool
-- to text, a BrickColor to a Color3, an int rounded half away from zero and saturated; an enum takes an EnumItem of its own
-- enum only. Only the engine's styled properties take styles (ReflectionService:GetStyledPropertyNames); some legacy names
-- are styled through their current property (BackgroundColor, Transparency, TextColor, Font), others not (BorderColor,
-- FontSize, TextWrap). A styled value goes through the property's own clamps.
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
local L = Instance.new("TextLabel")
L.Name = "L"
L.Parent = Gui
local Img = Instance.new("ImageLabel")
Img.Name = "Img"
Img.Parent = Gui
Gui.Parent = Root
local Warnings = {}
game:GetService("LogService").MessageOut:Connect(function(Text)
	if string.find(Text, "Style", 1, true) then
		table.insert(Warnings, Text)
	end
end)
local function Show(V)
	local T = typeof(V)
	if T == "number" then return "number:" .. P.num(V) end
	if T == "Color3" then return string.format("Color3:%d,%d,%d", math.round(V.R * 255), math.round(V.G * 255), math.round(V.B * 255)) end
	if T == "table" then return "table" end
	return T .. ":" .. tostring(V)
end
local Rule = Instance.new("StyleRule")
Rule.Name = "Probe"
Rule.Parent = Sheet
local function Case(Target, Name, Value, Label)
	Rule.Selector = "#" .. Target.Name
	table.clear(Warnings)
	local Set = P.try(function() Rule:SetProperty(Name, Value) end)
	local Got = P.try(function() return Show(Rule:GetProperty(Name)) end)
	Settle()
	local Styled = P.try(function() return Show(Target:GetStyled(Name)) end)
	local Own = P.try(function() return Show(Target[Name]) end)
	print(string.format("%s %s = %s | set %s | get %s | styled %s | own %s%s", Target.Name, Name, Label or Show(Value), Set, Got, Styled, Own,
		if #Warnings > 0 then " | warn " .. table.concat(Warnings, " ; ") else ""))
	pcall(function() Rule:SetProperty(Name, nil) end)
	Settle()
end
-- names
for _, Pair in {
	{ "BackgroundColor3", Color3.fromRGB(10, 20, 30) }, { "Size", UDim2.fromOffset(33, 44) }, { "Visible", false }, { "Text", "hello" },
	{ "Name", "Other" }, { "Parent", workspace }, { "Archivable", false }, { "ClassName", "Frame" }, { "AbsoluteSize", Vector2.new(1, 1) },
	{ "GuiState", Enum.GuiState.Hover }, { "TextBounds", Vector2.new(1, 1) }, { "Nope", 1 }, { "size", UDim2.fromOffset(1, 1) },
	{ "RobloxLocked", true }, { "Tags", {} },
	{ "BackgroundColor", BrickColor.new("Bright red") }, { "Transparency", 0.5 }, { "TextColor", BrickColor.new("Bright red") },
	{ "Font", Enum.Font.Arial }, { "BorderColor", BrickColor.new("Bright red") }, { "FontSize", Enum.FontSize.Size24 }, { "TextWrap", true },
} do
	Case(L, Pair[1], Pair[2])
end
-- legacy names and their current properties
for _, Pair in { { "BackgroundColor", "BackgroundColor3", BrickColor.new("Bright red") }, { "Transparency", "BackgroundTransparency", 0.5 },
	{ "TextColor", "TextColor3", BrickColor.new("Bright red") }, { "Font", "FontFace", Enum.Font.Arial }, { "BorderColor", "BorderColor3", BrickColor.new("Bright red") },
	{ "FontSize", "TextSize", Enum.FontSize.Size24 }, { "TextWrap", "TextWrapped", true } } do
	Rule.Selector = "#L"
	Rule:SetProperty(Pair[1], Pair[3])
	Settle()
	print("legacy", Pair[1], "->", Pair[2], Show(L:GetStyled(Pair[2])), "| own", Show(L[Pair[2]]))
	Rule:SetProperty(Pair[1], nil)
end
-- casts
for _, Pair in {
	{ "BackgroundColor3", "red" }, { "BackgroundColor3", 5 }, { "BackgroundColor3", BrickColor.new("Bright red") }, { "BackgroundColor3", Vector3.new(1, 0, 0) },
	{ "BackgroundColor3", true }, { "Size", "100,100" }, { "Size", {} }, { "Size", Vector2.new(1, 2) }, { "Size", UDim.new(1, 2) },
	{ "BackgroundTransparency", "0.5" }, { "BackgroundTransparency", " 0.5 " }, { "BackgroundTransparency", "0x10" }, { "BackgroundTransparency", true },
	{ "BackgroundTransparency", 2 }, { "BackgroundTransparency", -1 }, { "Visible", 0 }, { "Visible", 1 }, { "Visible", "false" }, { "Visible", "" },
	{ "Text", 5 }, { "Text", 0.1 }, { "Text", true }, { "Text", Color3.new(1, 0, 0) }, { "Text", Enum.Font.Arial },
	{ "ZIndex", 2.7 }, { "ZIndex", 2.5 }, { "ZIndex", -2.5 }, { "ZIndex", "4" }, { "LayoutOrder", 2 ^ 40 }, { "LayoutOrder", -(2 ^ 40) }, { "LayoutOrder", 0 / 0 },
	{ "TextXAlignment", Enum.TextXAlignment.Left }, { "TextXAlignment", "Right" }, { "TextXAlignment", 2 }, { "TextXAlignment", Enum.Font.Arial },
	{ "TextSize", 0 / 0 }, { "TextSize", math.huge }, { "TextSize", 1000 }, { "TextSize", -5 },
	{ "FontFace", "rbxasset://fonts/families/Arial.json" }, { "Rotation", "12" }, { "MaxVisibleGraphemes", 3.5 },
} do
	Case(L, Pair[1], Pair[2], if Pair[2] ~= Pair[2] then "nan" elseif type(Pair[2]) == "string" then "string:" .. Pair[2] else nil)
end
-- clamps: a direct write and a style alike
for _, Case2 in { { Img, "ImageTransparency", 3 }, { Img, "ImageTransparency", -1 }, { L, "AnchorPoint", Vector2.new(3, -4) }, { L, "TextTransparency", 2 },
	{ L, "TextStrokeTransparency", -2 }, { L, "LineHeight", 9 }, { L, "TextSize", 200 }, { L, "MaxVisibleGraphemes", -5 }, { Img, "SliceScale", -1 } } do
	local Target, Name, Value = Case2[1], Case2[2], Case2[3]
	Rule.Selector = "#" .. Target.Name
	Rule:SetProperty(Name, Value)
	Settle()
	local Styled = Show(Target:GetStyled(Name))
	Rule:SetProperty(Name, nil)
	local Before = Target[Name]
	local Wrote = P.try(function() Target[Name] = Value end)
	print("clamp", Target.Name, Name, Show(Value), "| styled", Styled, "| written", Wrote, Show(Target[Name]))
	Target[Name] = Before
end
-- SetProperties replaces, keeps unknown names, casts nothing
print("setprops", P.try(function() Rule:SetProperties({ Size = UDim2.fromOffset(1, 1), Nope = 5, BackgroundColor3 = "x" }) end))
local Names = {}
for K, V in Rule:GetProperties() do
	table.insert(Names, K .. "=" .. Show(V))
end
table.sort(Names)
print("getprops", table.concat(Names, ","))
print("setprops replaces", P.try(function() Rule:SetProperties({ Text = "a" }) end), P.try(function()
	local N = 0
	for _ in Rule:GetProperties() do N += 1 end
	return N
end))
print("setprops errors", P.try(function() Rule:SetProperties({ [1] = 5 } :: any) end), P.try(function() Rule:SetProperties({ [true] = 5 } :: any) end),
	P.try(function() Rule:SetProperties(nil :: any) end), P.try(function() Rule:SetProperties("x" :: any) end))
print("setprop errors", P.try(function() Rule:SetProperty(nil :: any, 1) end), P.try(function() Rule:SetProperty(5 :: any, 1) end), P.try(function() return Show(Rule:GetProperty("5")) end),
	P.try(function() Rule:SetProperty("", 1) end), P.try(function() return Show(Rule:GetProperty("")) end))
print("getprop", P.try(function() return Show(Rule:GetProperty("Missing")) end), P.try(function() return Rule:GetProperty(nil :: any) end))
print("getprop is a copy", P.try(function()
	local T = Rule:GetProperties()
	T.Text = "changed"
	return Show(Rule:GetProperty("Text"))
end))
-- a value that fails to cast lets the rule below apply
local Lower = Instance.new("StyleRule")
Lower.Name = "Lower"
Lower.Selector = "#L"
Lower:SetProperty("BackgroundColor3", Color3.fromRGB(0, 255, 0))
Lower.Priority = -1
Lower.Parent = Sheet
Rule:SetProperties({ BackgroundColor3 = "bad" })
Rule.Selector = "#L"
table.clear(Warnings)
Settle()
print("fall through", Show(L:GetStyled("BackgroundColor3")), "|", table.concat(Warnings, " ; "))
table.clear(Warnings)
Rule:SetProperty("BackgroundTransparency", 0.5)
Settle()
print("warned again at the next pass", #Warnings)
table.clear(Warnings)
Settle()
print("no pass for the rule, no warning", #Warnings)
-- the CornerRadius rule
local Corner = Instance.new("UICorner")
Corner.Parent = L
local CornerRule = Instance.new("StyleRule")
CornerRule.Selector = "UICorner"
CornerRule:SetProperties({ CornerRadius = UDim.new(0, 4), TopLeftRadius = UDim.new(0, 9) })
CornerRule.Parent = Sheet
table.clear(Warnings)
Settle()
print("corner radius and a corner", Show(Corner:GetStyled("CornerRadius")), Show(Corner:GetStyled("TopLeftRadius")), "|", table.concat(Warnings, " ; "))
Gui:Destroy()
