-- StyleQuery and pseudo-instance rules past style_queries and style_pseudo: a query where no StyleLink exists, out of the
-- DataModel and under ReplicatedStorage; IsActive's Changed; a pseudo-instance no value styles; GetStyled's selector on other
-- classes, other names and blank text; what a pseudo-instance's own value change fires on its instance; a per-corner radius
-- through CornerRadius.
local Players = game:GetService("Players")
local LP = Players.LocalPlayer
local Root = if LP then LP:WaitForChild("PlayerGui") else workspace
local function Frames(N)
	for _ = 1, N do
		task.wait()
	end
end
-- queries before any StyleLink exists
local QGui = Instance.new("ScreenGui")
QGui.Name = "Q"
local QF = Instance.new("Frame")
QF.Name = "QF"
QF.Size = UDim2.fromOffset(100, 50)
QF.Parent = QGui
local Open = Instance.new("StyleQuery")
Open.Name = "Open"
Open.Parent = QF
local Capped = Instance.new("StyleQuery")
Capped.Name = "Capped"
Capped:SetCondition("MaxSize", Vector2.new(5000, 5000))
Capped.Parent = QF
local Changes, Signals = {}, 0
Open.Changed:Connect(function(Name) table.insert(Changes, Name) end)
Open:GetPropertyChangedSignal("IsActive"):Connect(function() Signals += 1 end)
QGui.Parent = Root
Frames(4)
print("no link anywhere", Open.IsActive, Capped.IsActive, "| changed", table.concat(Changes, ","), Signals)
local Away = Instance.new("Frame")
local AwayQuery = Instance.new("StyleQuery")
AwayQuery.Parent = Away
local Stored = Instance.new("Frame")
local StoredQuery = Instance.new("StyleQuery")
StoredQuery.Parent = Stored
Stored.Parent = game:GetService("ReplicatedStorage")
Frames(4)
print("out of the DataModel", AwayQuery.IsActive, "| under ReplicatedStorage", StoredQuery.IsActive)
-- with a link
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
	local Count = 0
	repeat
		task.wait()
		Count += 1
	until Sentinel:GetStyled("LayoutOrder") == Tick or Count > 30
end
local A = Instance.new("Frame")
A.Name = "A"
A.Parent = Gui
Gui.Parent = Root
Settle()
print("with a link elsewhere", Open.IsActive, Capped.IsActive, "| away", AwayQuery.IsActive, "| stored", StoredQuery.IsActive, "| changed", table.concat(Changes, ","), Signals)
Capped:SetCondition("MaxSize", Vector2.new(1, 1))
Open:SetCondition("ReducedMotionEnabled", true)
Settle()
Frames(2)
print("conditions that fail", Open.IsActive, Capped.IsActive, "| changed", table.concat(Changes, ","), Signals)
Open:SetConditions({})
Settle()
Frames(2)
print("conditions that hold", Open.IsActive, "| changed", table.concat(Changes, ","), Signals)
QGui:Destroy()
-- pseudo-instances
local Bare = Instance.new("StyleRule")
Bare.Selector = "#A::UICorner"
Bare.Parent = Sheet
Settle()
print("a rule with no values", P.try(function() return tostring(A:GetStyled("CornerRadius", "::UICorner")) end))
for _, Case in { { "CornerRadius", "::Frame" }, { "CornerRadius", "::UIBlur" }, { "CornerRadius", "::UIDragDetector" }, { "CornerRadius", "::UIComponent" },
	{ "Name", "::UICorner" }, { "Parent", "::UICorner" }, { "ClassName", "::UICorner" }, { "Archivable", "::UICorner" }, { "CornerRadius", "  " },
	{ "BackgroundTransparency", "  " }, { "CornerRadius", "::uicorner" }, { "CornerRadius", "::UICorner " }, { "CornerRadius", "::UICorner\n" } } do
	print("getstyled", Case[1], "[" .. Case[2] .. "]", P.try(function() return tostring(A:GetStyled(Case[1], Case[2])) end))
end
print("getstyled nil selector", P.try(function() return tostring(A:GetStyled("BackgroundTransparency", nil)) end))
local RealCorner = Instance.new("UICorner")
RealCorner.Parent = A
for _, Case in { { RealCorner, "CornerRadius", "" }, { RealCorner, "CornerRadius", "::UIStroke" }, { Gui, "AutoLocalize", "" }, { Gui, "AutoLocalize", "::UIPadding" },
	{ Sheet, "Name", "" }, { Sheet, "Name", "::UICorner" } } do
	print("getstyled on", Case[1].ClassName, Case[2], "[" .. Case[3] .. "]", P.try(function() return tostring(Case[1]:GetStyled(Case[2], Case[3])) end))
end
RealCorner:Destroy()
-- a ScreenGui's pseudo-instance
local GuiPad = Instance.new("StyleRule")
GuiPad.Selector = "ScreenGui::UIPadding"
GuiPad:SetProperty("PaddingTop", UDim.new(0, 7))
GuiPad.Parent = Sheet
Settle()
print("a ScreenGui's UIPadding", P.try(function() return tostring(Gui:GetStyled("PaddingTop", "::UIPadding")) end))
-- what a change of a pseudo-instance's value fires on its instance
Bare:SetProperty("CornerRadius", UDim.new(0, 4))
Settle()
local Styled, Own = 0, 0
local C1 = A.StyledPropertiesChanged:Connect(function() Styled += 1 end)
local C2 = A:GetStyledPropertyChangedSignal("BackgroundTransparency"):Connect(function() Own += 1 end)
Bare:SetProperty("CornerRadius", UDim.new(0, 6))
Settle()
Frames(2)
print("a pseudo-instance's value changed", P.try(function() return tostring(A:GetStyled("CornerRadius", "::UICorner")) end), "| StyledPropertiesChanged", Styled, "BackgroundTransparency's", Own)
Bare.Selector = "#Nope::UICorner"
Settle()
Frames(2)
print("the pseudo-instance goes", P.try(function() return tostring(A:GetStyled("CornerRadius", "::UICorner")) end), "| StyledPropertiesChanged", Styled, "BackgroundTransparency's", Own)
C1:Disconnect()
C2:Disconnect()
-- one corner's radius
Bare.Selector = "#A::UICorner"
Bare:SetProperties({ TopLeftRadius = UDim.new(0, 5) })
Settle()
print("TopLeftRadius alone", P.try(function()
	return tostring(A:GetStyled("CornerRadius", "::UICorner")) .. " | " .. tostring(A:GetStyled("TopLeftRadius", "::UICorner")) .. " | " .. tostring(A:GetStyled("TopRightRadius", "::UICorner"))
end))
Bare:SetProperties({ TopRightRadius = UDim.new(0, 5) })
Settle()
print("TopRightRadius alone", P.try(function()
	return tostring(A:GetStyled("CornerRadius", "::UICorner")) .. " | " .. tostring(A:GetStyled("TopLeftRadius", "::UICorner")) .. " | " .. tostring(A:GetStyled("TopRightRadius", "::UICorner"))
end))
local Later = Instance.new("StyleRule")
Later.Selector = "#A::UICorner"
Later:SetProperty("CornerRadius", UDim.new(0, 9))
Later.Parent = Sheet
Settle()
print("a later CornerRadius", P.try(function()
	return tostring(A:GetStyled("CornerRadius", "::UICorner")) .. " | " .. tostring(A:GetStyled("TopRightRadius", "::UICorner"))
end))
Gui:Destroy()
Stored:Destroy()
