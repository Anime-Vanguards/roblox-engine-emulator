-- Tokens: a rule value that is a string "$Name" (whitespace around it ignored) reads attribute Name, looked up on the rule
-- itself, then its parent rules, then its own sheet; a derived sheet's rules see their own sheet's attributes, not the
-- deriving sheet's; the instance, the link and the gui are not looked at. A token whose value is "$Other" reads on (a loop
-- stays the string). A missing token leaves the string, which then casts or warns as any string would. Only a whole value
-- is a token ("a $X" is text). A token change restyles at the next pass.
local Players = game:GetService("Players")
local LP = Players.LocalPlayer
local Root = if LP then LP:WaitForChild("PlayerGui") else workspace
local Gui = Instance.new("ScreenGui")
Gui.Name = "G"
local Sheet = Instance.new("StyleSheet")
Sheet.Name = "S1"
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
	return T .. ":" .. tostring(V)
end
local Rule = Instance.new("StyleRule")
Rule.Name = "Probe"
Rule.Selector = "#L"
Rule.Parent = Sheet
Sheet:SetAttribute("Primary", Color3.fromRGB(200, 100, 50))
Sheet:SetAttribute("Num", 0.5)
Sheet:SetAttribute("Greeting", "hi")
Sheet:SetAttribute("Alias", "$Primary")
Sheet:SetAttribute("Two", "$Alias")
Sheet:SetAttribute("Loop", "$Loop")
Sheet:SetAttribute("Ping", "$Pong")
Sheet:SetAttribute("Pong", "$Ping")
Sheet:SetAttribute("SizeTok", UDim2.fromOffset(9, 9))
Sheet:SetAttribute("Flag", true)
Sheet:SetAttribute("Bad", "$Missing")
local function Case(Name, Value)
	table.clear(Warnings)
	Rule:SetProperty(Name, Value)
	Settle()
	print(string.format("%s = %q | styled %s%s", Name, Value, Show(L:GetStyled(Name)), if #Warnings > 0 then " | warn " .. table.concat(Warnings, " ; ") else ""))
	Rule:SetProperty(Name, nil)
end
for _, Pair in {
	{ "BackgroundColor3", "$Primary" }, { "BackgroundColor3", "$primary" }, { "BackgroundColor3", "$Nope" }, { "BackgroundColor3", "$Num" },
	{ "BackgroundColor3", "$Alias" }, { "BackgroundColor3", "$Two" }, { "BackgroundColor3", "$Loop" }, { "BackgroundColor3", "$Ping" },
	{ "BackgroundColor3", "$Bad" }, { "BackgroundColor3", "$" }, { "BackgroundColor3", "$$Primary" }, { "BackgroundColor3", " $Primary" },
	{ "BackgroundColor3", "$Primary " }, { "BackgroundColor3", "\t$Primary\n" }, { "BackgroundColor3", "$Pri mary" },
	{ "BackgroundTransparency", "$Num" }, { "BackgroundTransparency", "$Flag" }, { "Visible", "$Flag" }, { "Visible", "$Num" },
	{ "Text", "$Greeting" }, { "Text", "$5" }, { "Text", "$Nope" }, { "Text", "$Primary" }, { "Text", "$Num" }, { "Text", "a $Greeting" },
	{ "Text", "$Greeting!" }, { "Size", "$SizeTok" }, { "TextXAlignment", "$Greeting" },
} do
	Case(Pair[1], Pair[2])
end
-- where a token is looked up
Rule:SetProperty("BackgroundColor3", "$Where")
local function Where(Label)
	Settle()
	print("where", Label, Show(L:GetStyled("BackgroundColor3")))
end
Where("nowhere")
L:SetAttribute("Where", Color3.fromRGB(1, 1, 1))
Where("on the instance")
Gui:SetAttribute("Where", Color3.fromRGB(2, 2, 2))
Where("on the gui")
Link:SetAttribute("Where", Color3.fromRGB(4, 4, 4))
Where("on the link")
local Base = Instance.new("StyleSheet")
Base.Name = "Base"
Base.Parent = Gui
Base:SetAttribute("Where", Color3.fromRGB(5, 5, 5))
local Derive = Instance.new("StyleDerive")
Derive.StyleSheet = Base
Derive.Parent = Sheet
Where("on a derived sheet")
Derive:SetAttribute("Where", Color3.fromRGB(3, 3, 3))
Where("on the derive")
Sheet:SetAttribute("Where", Color3.fromRGB(6, 6, 6))
Where("on the sheet")
local Outer = Instance.new("StyleRule")
Outer.Selector = "#L"
Outer.Parent = Sheet
Rule.Parent = Outer
Rule.Selector = ":Idle"
Outer:SetAttribute("Where", Color3.fromRGB(7, 7, 7))
Where("on the parent rule")
Rule:SetAttribute("Where", Color3.fromRGB(8, 8, 8))
Where("on the rule")
Rule:SetAttribute("Where", nil)
Where("rule's removed")
Outer:SetAttribute("Where", nil)
Where("parent rule's removed")
Sheet:SetAttribute("Where", nil)
Where("sheet's removed")
Rule.Parent = Sheet
Rule.Selector = "#L"
Outer:Destroy()
-- a derived sheet's rule and the deriving sheet's tokens
local BaseRule = Instance.new("StyleRule")
BaseRule.Selector = "#L"
BaseRule:SetProperty("TextColor3", "$Mine")
BaseRule.Parent = Base
Sheet:SetAttribute("Mine", Color3.fromRGB(8, 8, 8))
Base:SetAttribute("Mine", Color3.fromRGB(9, 9, 9))
Settle()
print("derived rule, both sheets have it", Show(L:GetStyled("TextColor3")))
Base:SetAttribute("Mine", nil)
Settle()
print("derived rule, only the deriving sheet has it", Show(L:GetStyled("TextColor3")))
-- a token chain across sheets
Base:SetAttribute("Chain", "$Primary")
BaseRule:SetProperty("TextColor3", "$Chain")
Settle()
print("derived chain to the deriving sheet's token", Show(L:GetStyled("TextColor3")))
-- changes
Rule:SetProperty("BorderColor3", "$Primary")
Settle()
Sheet:SetAttribute("Primary", Color3.fromRGB(0, 255, 0))
local Now = Show(L:GetStyled("BorderColor3"))
Settle()
print("token changed", Now, "->", Show(L:GetStyled("BorderColor3")))
Sheet:SetAttribute("Alias", "$Num")
Rule:SetProperty("BorderColor3", "$Alias")
table.clear(Warnings)
Settle()
print("alias retargeted to a number", Show(L:GetStyled("BorderColor3")), "|", table.concat(Warnings, " ; "))
Sheet:SetAttribute("Alias", nil)
table.clear(Warnings)
Settle()
print("alias removed", Show(L:GetStyled("BorderColor3")), "|", table.concat(Warnings, " ; "))
Gui:Destroy()
