-- What a property keeps of a number or Vector2 out of its range, written directly and given by a style: each case writes
-- the value to one instance and styles another with it, then prints both reads (the written one, GetStyled of the styled
-- one). Transparencies, AnchorPoint, LineHeight, MaxVisibleGraphemes, TextSize, the text size constraint's sizes, an int
-- rounded, BorderSizePixel, UIScale, stroke and aspect ratio numbers.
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
local SentinelRule = Instance.new("StyleRule")
SentinelRule.Selector = "#Sentinel"
SentinelRule.Parent = Sheet
local Holder = Instance.new("Frame")
Holder.Name = "Holder"
Holder.Parent = Gui
Gui.Parent = Root
local Cases = {
	{ "ImageLabel", "ImageTransparency", { -0.5, 1.5, 0 / 0, math.huge } },
	{ "Frame", "AnchorPoint", { Vector2.new(-1, 2), Vector2.new(0 / 0, 0.5), Vector2.new(0.25, math.huge) } },
	{ "TextLabel", "LineHeight", { -2, 0, 0.5, 1, 3.5, 0 / 0, math.huge } },
	{ "TextLabel", "MaxVisibleGraphemes", { -5, -1.5, 2.5, -2.5, 2 ^ 40, -(2 ^ 40), 0 / 0 } },
	{ "TextLabel", "TextSize", { -5, 0, 0.5, 14.7, 200 } },
	{ "TextLabel", "TextTransparency", { 2, -1 } },
	{ "ScrollingFrame", "ScrollBarImageTransparency", { 2, -1 } },
	{ "ScrollingFrame", "ScrollBarThickness", { -5, 2.5 } },
	{ "CanvasGroup", "GroupTransparency", { 2, -1 } },
	{ "Frame", "BackgroundTransparency", { 2, -1 } },
	{ "Frame", "BorderSizePixel", { -3, 200, 2.5 } },
	{ "Frame", "ZIndex", { 2.5, 2.7, -2.5 } },
	{ "Frame", "Rotation", { 400 } },
	{ "UITextSizeConstraint", "MaxTextSize", { 0, 200, 2.5 } },
	{ "UITextSizeConstraint", "MinTextSize", { -3, 0, 200 } },
	{ "UIStroke", "Transparency", { 2, -1 } },
	{ "UIStroke", "Thickness", { -1 } },
	{ "UIShadow", "Transparency", { 2, -1 } },
	{ "UIBlur", "Transparency", { 2, -1 } },
	{ "UIScale", "Scale", { 0, -1, 5000 } },
	{ "UIAspectRatioConstraint", "AspectRatio", { 0, -1 } },
}
local Count = 0
local Made = {}
for _, Case in Cases do
	for _, Value in Case[3] do
		Count += 1
		local Ok, Styled = pcall(Instance.new, Case[1])
		if not Ok then
			print(Case[1], "new failed")
			break
		end
		Styled.Name = "S" .. Count
		Styled.Parent = Holder
		local Rule = Instance.new("StyleRule")
		Rule.Selector = "#" .. Styled.Name
		Rule:SetProperty(Case[2], Value)
		Rule.Parent = Sheet
		table.insert(Made, { Case[1], Case[2], Value, Styled })
	end
end
SentinelRule:SetProperty("LayoutOrder", 1)
local Frames = 0
repeat
	task.wait()
	Frames += 1
until Sentinel:GetStyled("LayoutOrder") == 1 or Frames > 30
local function Show(V)
	if typeof(V) == "number" then
		return P.num(V)
	end
	if typeof(V) == "Vector2" then
		return P.num(V.X) .. ", " .. P.num(V.Y)
	end
	return tostring(V)
end
for _, Entry in Made do
	local Class, Name, Value, Styled = Entry[1], Entry[2], Entry[3], Entry[4]
	local Written = Instance.new(Class)
	local Wrote = P.try(function() (Written :: any)[Name] = Value end)
	print(string.format("%s.%s %s | written %s %s | styled %s", Class, Name, Show(Value), Wrote, Show((Written :: any)[Name]), Show(Styled:GetStyled(Name))))
	Written:Destroy()
end
Gui:Destroy()
