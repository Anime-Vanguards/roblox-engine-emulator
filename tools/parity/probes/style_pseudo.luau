-- Pseudo-instances ("Frame::UICorner"): a rule ending in ::<class> gives each matched instance a hidden instance of that
-- class (the UI components but UIDragDetector), styled by the rule. Scripts never see it (no child, no ChildAdded, no
-- FindFirstChild or QueryDescendants), but it takes effect (a ::UISizeConstraint limits AbsoluteSize, a ::UIListLayout
-- lays the children out), and GetStyled(name, "::<class>") reads its styled values. It goes when no rule makes it.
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
local A = Instance.new("Frame")
A.Name = "A"
A.Size = UDim2.fromOffset(200, 200)
A.Parent = Gui
local L1 = Instance.new("TextLabel")
L1.Name = "L1"
L1.Size = UDim2.fromOffset(100, 100)
L1.Parent = A
local B = Instance.new("Frame")
B.Name = "B"
B.Size = UDim2.fromOffset(100, 100)
B.Parent = A
Gui.Parent = Root
local Added = 0
A.ChildAdded:Connect(function() Added += 1 end)
A.DescendantAdded:Connect(function() Added += 1 end)
local Rule = Instance.new("StyleRule")
Rule.Parent = Sheet
for _, Class in { "UICorner", "UIStroke", "UIPadding", "UIGradient", "UIAspectRatioConstraint", "UISizeConstraint", "UITextSizeConstraint",
	"UIListLayout", "UIGridLayout", "UIScale", "UIFlexItem", "UIPageLayout", "UITableLayout", "UIShadow", "UIBlur", "UIDragDetector",
	"UIComponent", "UIBase", "UIConstraint", "UILayout", "UIGridStyleLayout", "Frame", "Folder", "Part", "uicorner", "Nope" } do
	Rule.Selector = "Frame::" .. Class
	Settle()
	print("pseudo " .. Class, "err=[" .. Rule.SelectorError .. "]")
end
Rule.Selector = "#A::UISizeConstraint"
Rule:SetProperty("MaxSize", Vector2.new(50, 40))
Settle()
print("size constraint", tostring(A.AbsoluteSize), "| children", #A:GetChildren(), "descendants", #A:GetDescendants(), "added", Added,
	"| find", tostring(A:FindFirstChildOfClass("UISizeConstraint")), tostring(A:FindFirstChild("UISizeConstraint")),
	"| query", P.try(function() return #A:QueryDescendants("UISizeConstraint") end))
print("getstyled", P.try(function() return tostring(A:GetStyled("MaxSize", "::UISizeConstraint")) end),
	P.try(function() return tostring(A:GetStyled("MinSize", "::UISizeConstraint")) end))
-- a real constraint beside the pseudo one
local Real = Instance.new("UISizeConstraint")
Real.MaxSize = Vector2.new(30, 300)
Real.Parent = A
Settle()
print("with a real constraint", tostring(A.AbsoluteSize))
Real:Destroy()
Rule.Selector = "#A::UIListLayout"
Rule:SetProperties({ Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.Name })
Settle()
print("list layout", tostring(A.AbsoluteSize), "| B", tostring(B.AbsolutePosition), "| L1", tostring(L1.AbsolutePosition))
Rule.Selector = "#Nothing"
Settle()
print("no rule makes it", tostring(A.AbsoluteSize), "| B", tostring(B.AbsolutePosition), "| L1", tostring(L1.AbsolutePosition),
	"| getstyled", P.try(function() return tostring(A:GetStyled("Padding", "::UIListLayout")) end))
-- GetStyled's selector argument
local Corner = Instance.new("StyleRule")
Corner.Selector = "#A::UICorner"
Corner:SetProperty("CornerRadius", UDim.new(0, 9))
Corner.Parent = Sheet
Settle()
for _, Case in { { "CornerRadius", "::UICorner" }, { "TopLeftRadius", "::UICorner" }, { "CornerRadius", "UICorner" }, { "BackgroundTransparency", "" },
	{ "BackgroundTransparency", "::UICorner" }, { "CornerRadius", "::UIStroke" }, { "CornerRadius", "::Nope" }, { "BackgroundTransparency", ":Hover" },
	{ "BackgroundTransparency", "#A" }, { "BackgroundTransparency", "Frame" }, { "BackgroundTransparency", "!!" }, { "CornerRadius", " ::UICorner " },
	{ "CornerRadius", "::UICorner::UIStroke" }, { "CornerRadius", "::UICorner, ::UIStroke" } } do
	print("getstyled", Case[1], "[" .. Case[2] .. "]", P.try(function() return tostring(A:GetStyled(Case[1], Case[2])) end))
end
print("getstyled on a frame with no pseudo", P.try(function() return tostring(B:GetStyled("CornerRadius", "::UICorner")) end))
-- a pseudo-instance's values follow state and tokens
Sheet:SetAttribute("R", UDim.new(0, 3))
Corner:SetProperty("CornerRadius", "$R")
Settle()
print("token value", tostring(A:GetStyled("CornerRadius", "::UICorner")))
local Idle = Instance.new("StyleRule")
Idle.Selector = "#A:Idle::UICorner"
Idle:SetProperty("CornerRadius", UDim.new(0, 12))
Idle.Parent = Sheet
Settle()
print("state rule on the pseudo", tostring(A:GetStyled("CornerRadius", "::UICorner")), "err=[" .. Idle.SelectorError .. "]")
-- two rules making the same pseudo-instance
local Stroke1 = Instance.new("StyleRule")
Stroke1.Selector = "#A::UIStroke"
Stroke1:SetProperty("Thickness", 3)
Stroke1.Parent = Sheet
local Stroke2 = Instance.new("StyleRule")
Stroke2.Selector = "Frame::UIStroke"
Stroke2:SetProperty("Color", Color3.new(1, 0, 0))
Stroke2.Parent = Sheet
Settle()
print("two rules, one stroke", P.try(function() return P.num(A:GetStyled("Thickness", "::UIStroke")) end), P.try(function() return tostring(A:GetStyled("Color", "::UIStroke")) end),
	"| B's stroke", P.try(function() return P.num(B:GetStyled("Thickness", "::UIStroke")) end))
print("children still", #A:GetChildren(), "added", Added)
Gui:Destroy()
