-- The styled properties no style reaches: ScrollingFrame.SelectionGroup, CanvasGroup.ClipsDescendants and UITableLayout.FillDirection
-- are listed by GetStyledPropertyNames, yet a rule's value reaches none of them, either value, on a fresh instance, after
-- ResetPropertyToDefault or after its own value is written back (IsPropertyModified false all along), where the same property of
-- another class takes it (the controls). A UITableLayout pseudo-instance is never made. Then every styled property of every class
-- a script makes: a fresh instance's IsPropertyModified, and whether a second value (another than style_properties' one) is styled.
local Players = game:GetService("Players")
local LP = Players.LocalPlayer
local Root = if LP then LP:WaitForChild("PlayerGui") else workspace
local Gui = Instance.new("ScreenGui")
Gui.Name = "G"
local Holder = Instance.new("Frame")
Holder.Name = "Holder"
Holder.Parent = Gui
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
local Tick = 0
local function Settle()
	Tick += 1
	SentinelRule:SetProperty("LayoutOrder", Tick)
	local Count = 0
	repeat
		task.wait()
		Count += 1
	until Sentinel:GetStyled("LayoutOrder") == Tick or Count > 30
	task.wait()
end
Gui.Parent = Root
Settle()
local Made = 0
local function Styled(Class, Prop, Value)
	Made += 1
	local I = Instance.new(Class)
	I.Name = "I" .. Made
	local Rule = Instance.new("StyleRule")
	Rule.Selector = "#" .. I.Name
	Rule:SetProperty(Prop, Value)
	Rule.Parent = Sheet
	I.Parent = Holder
	return I, Rule
end
local function Show(V)
	if typeof(V) == "number" then
		return P.num(V)
	end
	return tostring(V)
end
-- the three and their controls, each with both values
local Cases = {
	{ "ScrollingFrame", "SelectionGroup", true, false },
	{ "CanvasGroup", "ClipsDescendants", true, false },
	{ "UITableLayout", "FillDirection", Enum.FillDirection.Horizontal, Enum.FillDirection.Vertical },
	{ "ScrollingFrame", "ClipsDescendants", true, false },
	{ "Frame", "SelectionGroup", true, false },
	{ "Frame", "ClipsDescendants", true, false },
	{ "CanvasGroup", "SelectionGroup", true, false },
	{ "UIListLayout", "FillDirection", Enum.FillDirection.Horizontal, Enum.FillDirection.Vertical },
	{ "UIGridLayout", "FillDirection", Enum.FillDirection.Horizontal, Enum.FillDirection.Vertical },
	{ "UIPageLayout", "FillDirection", Enum.FillDirection.Horizontal, Enum.FillDirection.Vertical },
	{ "TextBox", "SelectionGroup", true, false },
	{ "ImageButton", "SelectionGroup", true, false },
	{ "ViewportFrame", "ClipsDescendants", true, false },
}
local Rows = {}
for _, Case in Cases do
	for At = 3, 4 do
		local I, Rule = Styled(Case[1], Case[2], Case[At])
		table.insert(Rows, { I, Rule, Case[1], Case[2], Case[At], Show(I[Case[2]]), I:IsPropertyModified(Case[2]) })
	end
end
Settle()
for _, Row in Rows do
	local I, Prop = Row[1], Row[4]
	print("fresh", Row[3], Prop, "styled", Show(Row[5]), "| own", Row[6], "modified", Row[7], "| GetStyled", Show(I:GetStyled(Prop)))
end
for _, Row in Rows do
	local I, Prop = Row[1], Row[4]
	I:ResetPropertyToDefault(Prop)
	Row[6], Row[7] = Show(I[Prop]), I:IsPropertyModified(Prop)
end
Settle()
for _, Row in Rows do
	local I, Prop = Row[1], Row[4]
	print("reset", Row[3], Prop, "styled", Show(Row[5]), "| own", Row[6], "modified", Row[7], "| GetStyled", Show(I:GetStyled(Prop)))
end
-- written the value it has
for _, Row in Rows do
	local I, Prop = Row[1], Row[4]
	I[Prop] = I[Prop]
	Row[6], Row[7] = Show(I[Prop]), I:IsPropertyModified(Prop)
end
Settle()
for _, Row in Rows do
	local I, Prop = Row[1], Row[4]
	print("rewritten", Row[3], Prop, "styled", Show(Row[5]), "| own", Row[6], "modified", Row[7], "| GetStyled", Show(I:GetStyled(Prop)))
end
-- clones of fresh ones
for _, Case in Cases do
	local I = Instance.new(Case[1])
	local C = I:Clone()
	print("clone", Case[1], Case[2], "own", Show(C[Case[2]]), "modified", C:IsPropertyModified(Case[2]), "| original modified", I:IsPropertyModified(Case[2]))
end
-- the pseudo-instance's FillDirection
local PS = Instance.new("Frame")
PS.Name = "PS"
PS.Parent = Holder
for _, Case in { { "UITableLayout", Enum.FillDirection.Horizontal }, { "UITableLayout", Enum.FillDirection.Vertical }, { "UIListLayout", Enum.FillDirection.Horizontal }, { "UIGridLayout", Enum.FillDirection.Vertical } } do
	local Rule = Instance.new("StyleRule")
	Rule.Selector = "#PS::" .. Case[1]
	Rule:SetProperty("FillDirection", Case[2])
	Rule.Parent = Sheet
	Settle()
	print("pseudo", Case[1], "styled", Show(Case[2]), "| GetStyled", P.try(function() return Show(PS:GetStyled("FillDirection", "::" .. Case[1])) end))
	Rule:Destroy()
end
-- every styled property of every class a script makes: a fresh instance's IsPropertyModified, and a second styled value
local List = {
	{ "AdGui", { "AutoLocalize", "SelectionGroup" } },
	{ "BillboardGui", { "AutoLocalize", "SelectionGroup" } },
	{ "CanvasGroup", { "Active", "AnchorPoint", "AutoLocalize", "AutomaticSize", "BackgroundColor3", "BackgroundTransparency", "BorderColor3", "BorderMode", "BorderSizePixel", "ClipsDescendants", "GroupColor3", "GroupTransparency", "InputSink", "Interactable", "LayoutOrder", "Position", "Rotation", "Selectable", "SelectionGroup", "SelectionOrder", "Size", "SizeConstraint", "Visible", "ZIndex" } },
	{ "Frame", { "Active", "AnchorPoint", "AutoLocalize", "AutomaticSize", "BackgroundColor3", "BackgroundTransparency", "BorderColor3", "BorderMode", "BorderSizePixel", "ClipsDescendants", "InputSink", "Interactable", "LayoutOrder", "Position", "Rotation", "Selectable", "SelectionGroup", "SelectionOrder", "Size", "SizeConstraint", "Style", "Visible", "ZIndex" } },
	{ "GuiBase2d", { "AutoLocalize", "SelectionGroup" } },
	{ "GuiButton", { "Active", "AnchorPoint", "AutoButtonColor", "AutoLocalize", "AutomaticSize", "BackgroundColor3", "BackgroundTransparency", "BorderColor3", "BorderMode", "BorderSizePixel", "ClipsDescendants", "InputSink", "Interactable", "LayoutOrder", "Modal", "Position", "Rotation", "Selectable", "SelectionGroup", "SelectionOrder", "Size", "SizeConstraint", "Style", "Visible", "ZIndex" } },
	{ "GuiLabel", { "Active", "AnchorPoint", "AutoLocalize", "AutomaticSize", "BackgroundColor3", "BackgroundTransparency", "BorderColor3", "BorderMode", "BorderSizePixel", "ClipsDescendants", "InputSink", "Interactable", "LayoutOrder", "Position", "Rotation", "Selectable", "SelectionGroup", "SelectionOrder", "Size", "SizeConstraint", "Visible", "ZIndex" } },
	{ "GuiMain", { "AutoLocalize", "SelectionGroup" } },
	{ "GuiObject", { "Active", "AnchorPoint", "AutoLocalize", "AutomaticSize", "BackgroundColor3", "BackgroundTransparency", "BorderColor3", "BorderMode", "BorderSizePixel", "ClipsDescendants", "InputSink", "Interactable", "LayoutOrder", "Position", "Rotation", "Selectable", "SelectionGroup", "SelectionOrder", "Size", "SizeConstraint", "Visible", "ZIndex" } },
	{ "ImageButton", { "Active", "AnchorPoint", "AutoButtonColor", "AutoLocalize", "AutomaticSize", "BackgroundColor3", "BackgroundTransparency", "BorderColor3", "BorderMode", "BorderSizePixel", "ClipsDescendants", "HoverImage", "HoverImageContent", "Image", "ImageColor3", "ImageContent", "ImageRectOffset", "ImageRectSize", "ImageTransparency", "InputSink", "Interactable", "LayoutOrder", "Modal", "Position", "PressedImage", "PressedImageContent", "ResampleMode", "Rotation", "ScaleType", "Selectable", "SelectionGroup", "SelectionOrder", "Size", "SizeConstraint", "SliceCenter", "SliceScale", "Style", "TileSize", "Visible", "ZIndex" } },
	{ "ImageLabel", { "Active", "AnchorPoint", "AutoLocalize", "AutomaticSize", "BackgroundColor3", "BackgroundTransparency", "BorderColor3", "BorderMode", "BorderSizePixel", "ClipsDescendants", "Image", "ImageColor3", "ImageContent", "ImageRectOffset", "ImageRectSize", "ImageTransparency", "InputSink", "Interactable", "LayoutOrder", "Position", "ResampleMode", "Rotation", "ScaleType", "Selectable", "SelectionGroup", "SelectionOrder", "Size", "SizeConstraint", "SliceCenter", "SliceScale", "TileSize", "Visible", "ZIndex" } },
	{ "InputActionLabel", { "Active", "AnchorPoint", "AutoLocalize", "AutomaticSize", "BackgroundColor3", "BackgroundTransparency", "BorderColor3", "BorderMode", "BorderSizePixel", "ClipsDescendants", "FontFace", "ImageColor3", "ImageTransparency", "InputSink", "Interactable", "LayoutOrder", "Position", "Rotation", "Selectable", "SelectionGroup", "SelectionOrder", "Size", "SizeConstraint", "TextColor3", "TextSize", "TextTransparency", "TextWrapped", "TextXAlignment", "TextYAlignment", "Visible", "ZIndex" } },
	{ "LayerCollector", { "AutoLocalize", "SelectionGroup" } },
	{ "Path2D", { "Closed", "Color3", "Thickness", "Visible", "ZIndex" } },
	{ "ScreenGui", { "AutoLocalize", "SelectionGroup" } },
	{ "ScrollingFrame", { "Active", "AnchorPoint", "AutoLocalize", "AutomaticCanvasSize", "AutomaticSize", "BackgroundColor3", "BackgroundTransparency", "BorderColor3", "BorderMode", "BorderSizePixel", "BottomImage", "BottomImageContent", "CanvasSize", "ClipsDescendants", "ElasticBehavior", "HorizontalScrollBarInset", "InputSink", "Interactable", "LayoutOrder", "MidImage", "MidImageContent", "Position", "Rotation", "ScrollBarImageColor3", "ScrollBarImageTransparency", "ScrollBarThickness", "ScrollingDirection", "ScrollingEnabled", "Selectable", "SelectionGroup", "SelectionOrder", "Size", "SizeConstraint", "TopImage", "TopImageContent", "VerticalScrollBarInset", "VerticalScrollBarPosition", "Visible", "ZIndex" } },
	{ "SurfaceGui", { "AutoLocalize", "SelectionGroup" } },
	{ "SurfaceGuiBase", { "AutoLocalize", "SelectionGroup" } },
	{ "TextBox", { "Active", "AnchorPoint", "AutoLocalize", "AutomaticSize", "BackgroundColor3", "BackgroundTransparency", "BorderColor3", "BorderMode", "BorderSizePixel", "ClearTextOnFocus", "ClipsDescendants", "FontFace", "InputSink", "Interactable", "LayoutOrder", "LineHeight", "MaxVisibleGraphemes", "MultiLine", "OpenTypeFeatures", "PlaceholderColor3", "PlaceholderText", "Position", "RichText", "Rotation", "Selectable", "SelectionGroup", "SelectionOrder", "ShowNativeInput", "Size", "SizeConstraint", "Text", "TextColor3", "TextDirection", "TextEditable", "TextScaled", "TextSize", "TextStrokeColor3", "TextStrokeTransparency", "TextTransparency", "TextTruncate", "TextWrapped", "TextXAlignment", "TextYAlignment", "Visible", "ZIndex" } },
	{ "TextButton", { "Active", "AnchorPoint", "AutoButtonColor", "AutoLocalize", "AutomaticSize", "BackgroundColor3", "BackgroundTransparency", "BorderColor3", "BorderMode", "BorderSizePixel", "ClipsDescendants", "FontFace", "InputSink", "Interactable", "LayoutOrder", "LineHeight", "MaxVisibleGraphemes", "Modal", "OpenTypeFeatures", "Position", "RichText", "Rotation", "Selectable", "SelectionGroup", "SelectionOrder", "Size", "SizeConstraint", "Style", "Text", "TextColor3", "TextDirection", "TextScaled", "TextSize", "TextStrokeColor3", "TextStrokeTransparency", "TextTransparency", "TextTruncate", "TextWrapped", "TextXAlignment", "TextYAlignment", "Visible", "ZIndex" } },
	{ "TextChannelWindow", { "Active", "AnchorPoint", "AutoLocalize", "AutomaticSize", "BackgroundColor3", "BackgroundTransparency", "BorderColor3", "BorderMode", "BorderSizePixel", "ClipsDescendants", "InputSink", "Interactable", "LayoutOrder", "Position", "Rotation", "Selectable", "SelectionGroup", "SelectionOrder", "Size", "SizeConstraint", "Visible", "ZIndex" } },
	{ "TextLabel", { "Active", "AnchorPoint", "AutoLocalize", "AutomaticSize", "BackgroundColor3", "BackgroundTransparency", "BorderColor3", "BorderMode", "BorderSizePixel", "ClipsDescendants", "FontFace", "InputSink", "Interactable", "LayoutOrder", "LineHeight", "MaxVisibleGraphemes", "OpenTypeFeatures", "Position", "RichText", "Rotation", "Selectable", "SelectionGroup", "SelectionOrder", "Size", "SizeConstraint", "Text", "TextColor3", "TextDirection", "TextScaled", "TextSize", "TextStrokeColor3", "TextStrokeTransparency", "TextTransparency", "TextTruncate", "TextWrapped", "TextXAlignment", "TextYAlignment", "Visible", "ZIndex" } },
	{ "UIAspectRatioConstraint", { "AspectRatio", "AspectType", "DominantAxis" } },
	{ "UIBlur", { "Color", "Enabled", "Strength", "Transparency" } },
	{ "UICorner", { "BottomLeftRadius", "BottomRightRadius", "CornerRadius", "TopLeftRadius", "TopRightRadius" } },
	{ "UIFlexItem", { "FlexMode", "GrowRatio", "ItemLineAlignment", "ShrinkRatio" } },
	{ "UIGradient", { "Color", "Enabled", "Offset", "Rotation", "Scale", "TileMode", "Transparency", "Type" } },
	{ "UIGridLayout", { "CellPadding", "CellSize", "FillDirection", "FillDirectionMaxCells", "HorizontalAlignment", "SortOrder", "StartCorner", "VerticalAlignment" } },
	{ "UIGridStyleLayout", { "FillDirection", "HorizontalAlignment", "SortOrder", "VerticalAlignment" } },
	{ "UIListLayout", { "FillDirection", "HorizontalAlignment", "HorizontalFlex", "ItemLineAlignment", "Padding", "SortOrder", "VerticalAlignment", "VerticalFlex", "Wraps" } },
	{ "UIPadding", { "PaddingBottom", "PaddingLeft", "PaddingRight", "PaddingTop" } },
	{ "UIPageLayout", { "Animated", "Circular", "EasingDirection", "EasingStyle", "FillDirection", "GamepadInputEnabled", "HorizontalAlignment", "Padding", "ScrollWheelInputEnabled", "SortOrder", "TouchInputEnabled", "TweenTime", "VerticalAlignment" } },
	{ "UIScale", { "Scale" } },
	{ "UIShadow", { "BlurRadius", "Color", "Enabled", "Inset", "Mode", "Offset", "ShowBehindParent", "Spread", "Transparency", "ZIndex" } },
	{ "UISizeConstraint", { "MaxSize", "MinSize" } },
	{ "UIStroke", { "ApplyStrokeMode", "BorderOffset", "BorderStrokePosition", "Color", "Enabled", "LineJoinMode", "StrokeSizingMode", "Thickness", "Transparency", "ZIndex" } },
	{ "UITableLayout", { "FillDirection", "HorizontalAlignment", "SortOrder", "VerticalAlignment" } },
	{ "UITextSizeConstraint", { "MaxTextSize", "MinTextSize" } },
	{ "VideoDisplay", { "Active", "AnchorPoint", "AutoLocalize", "AutomaticSize", "BackgroundColor3", "BackgroundTransparency", "BorderColor3", "BorderMode", "BorderSizePixel", "ClipsDescendants", "InputSink", "Interactable", "LayoutOrder", "Position", "ResampleMode", "Rotation", "ScaleType", "Selectable", "SelectionGroup", "SelectionOrder", "Size", "SizeConstraint", "TileSize", "VideoColor3", "VideoRectOffset", "VideoRectSize", "VideoTransparency", "Visible", "ZIndex" } },
	{ "VideoFrame", { "Active", "AnchorPoint", "AutoLocalize", "AutomaticSize", "BackgroundColor3", "BackgroundTransparency", "BorderColor3", "BorderMode", "BorderSizePixel", "ClipsDescendants", "InputSink", "Interactable", "LayoutOrder", "Position", "Rotation", "Selectable", "SelectionGroup", "SelectionOrder", "Size", "SizeConstraint", "Visible", "ZIndex" } },
	{ "ViewportFrame", { "Active", "Ambient", "AnchorPoint", "AutoLocalize", "AutomaticSize", "BackgroundColor3", "BackgroundTransparency", "BorderColor3", "BorderMode", "BorderSizePixel", "ClipsDescendants", "ImageColor3", "ImageTransparency", "InputSink", "Interactable", "LayoutOrder", "LightColor", "LightDirection", "Position", "Rotation", "Selectable", "SelectionGroup", "SelectionOrder", "Size", "SizeConstraint", "Visible", "ZIndex" } },

}
for _, Row in List do
	local Ok, Probe = pcall(Instance.new, Row[1])
	if not Ok then
		continue
	end
	local Modified = {}
	for _, Prop in Row[2] do
		local Has, IsModified = pcall(function() return Probe:IsPropertyModified(Prop) end)
		if not Has then
			table.insert(Modified, Prop .. "!")
		elseif IsModified then
			table.insert(Modified, Prop)
		end
	end
	print("fresh modified", Row[1], table.concat(Modified, ","))
end
local function Other(V)
	local T = typeof(V)
	if T == "boolean" then
		return not V
	elseif T == "number" then
		if V >= 0 and V <= 1 then
			return if V == 0.5 then 0.25 else 0.5
		end
		return V + 2
	elseif T == "EnumItem" then
		for _, Item in V.EnumType:GetEnumItems() do
			if Item ~= V then
				return Item
			end
		end
	elseif T == "Color3" then
		return Color3.fromRGB(44, 55, 66)
	elseif T == "UDim2" then
		return UDim2.new(0.25, 9, 0.5, 11)
	elseif T == "UDim" then
		return UDim.new(0.5, 6)
	elseif T == "Vector2" then
		return Vector2.new(0.25, 0.75)
	elseif T == "string" then
		return "yy"
	end
	return nil
end
local Second = {}
for _, Row in List do
	local Ok = pcall(Instance.new, Row[1])
	if not Ok then
		continue
	end
	for _, Prop in Row[2] do
		local Fresh = Instance.new(Row[1])
		local Has, Own = pcall(function() return Fresh[Prop] end)
		if not Has then
			continue
		end
		local Value = Other(Own)
		if Value == nil then
			continue
		end
		local I = Styled(Row[1], Prop, Value)
		table.insert(Second, { I, Row[1], Prop, Value })
	end
end
Settle()
local Not = {}
local Order = {}
for _, Entry in Second do
	local I, Class, Prop, Value = Entry[1], Entry[2], Entry[3], Entry[4]
	if not Not[Class] then
		Not[Class] = {}
		table.insert(Order, Class)
	end
	local Ok, V = pcall(function() return I:GetStyled(Prop) end)
	local Same = Ok and (V == Value or (typeof(V) == "number" and typeof(Value) == "number" and math.abs(V - Value) < 1e-6))
	if not Same then
		table.insert(Not[Class], Prop .. "(" .. (if Ok then Show(V) else "!" .. P.err(V)) .. " for " .. Show(Value) .. ")")
	end
end
for _, Class in Order do
	print("second value not styled", Class, table.concat(Not[Class], ","))
end
Gui:Destroy()
