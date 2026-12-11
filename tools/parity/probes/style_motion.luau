-- parity: r-interface-time=30
-- Transitions past style_transitions: a reversal and a retarget part way, a reversal under Quad, DelayTime, RepeatCount,
-- Reverses, a zero time, which of two matching rules' transitions applies (a named one on one, a default or another named
-- one on a later rule), an instance entering a rule's reach, values that do not tween (text, a bool), a Color3, a UDim2, a
-- pseudo-instance's value and a value a rule stops setting. Printed: where each case ends, and on a client each frame's
-- GetStyled from the frame after the change (a server's frames are not 1/60 s apart).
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
F.Parent = Gui
local L = Instance.new("TextLabel")
L.Name = "L"
L.Parent = Gui
Gui.Parent = Root
local T = Instance.new("StyleRule")
T.Selector = "#F"
T:SetProperty("BackgroundTransparency", 1)
T.Parent = Sheet
Settle()
local function Linear(Time)
	return TweenInfo.new(Time, Enum.EasingStyle.Linear)
end
-- Change(), then Count frames of Read(): where it ends, and on a client every frame's value
local function Samples(Label, Change, Count, Read)
	Read = Read or function() return F:GetStyled("BackgroundTransparency") end
	Change()
	local Values = {}
	for Index = 1, Count do
		task.wait()
		Values[Index] = Read()
	end
	local Text = {}
	for _, Value in Values do
		table.insert(Text, if type(Value) == "number" then string.format("%.3f", Value) else tostring(Value))
	end
	print(Label, "ends", Text[#Text])
	if LP then
		print("  " .. Label, table.concat(Text, " "))
	end
end
local function Frames(N)
	for _ = 1, N do
		task.wait()
	end
end
T:SetPropertyTransition("BackgroundTransparency", Linear(0.2))
Samples("reversed after 6 frames", function()
	T:SetProperty("BackgroundTransparency", 0)
	Frames(6)
	T:SetProperty("BackgroundTransparency", 1)
end, 16)
Samples("retargeted to 0.75 after 6 frames", function()
	T:SetProperty("BackgroundTransparency", 0)
	Frames(6)
	T:SetProperty("BackgroundTransparency", 0.75)
end, 16)
T:SetProperty("BackgroundTransparency", 0)
Settle()
Frames(14)
T:SetPropertyTransition("BackgroundTransparency", TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out))
Samples("quad out reversed after 4 frames", function()
	T:SetProperty("BackgroundTransparency", 1)
	Frames(4)
	T:SetProperty("BackgroundTransparency", 0)
end, 16)
T:SetPropertyTransition("BackgroundTransparency", TweenInfo.new(0.2, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0.1))
Samples("delay 0.1", function() T:SetProperty("BackgroundTransparency", 1) end, 22)
T:SetPropertyTransition("BackgroundTransparency", TweenInfo.new(0.1, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 1, false, 0))
Samples("repeat 1", function() T:SetProperty("BackgroundTransparency", 0) end, 18)
T:SetPropertyTransition("BackgroundTransparency", TweenInfo.new(0.1, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, true, 0))
Samples("reverses", function() T:SetProperty("BackgroundTransparency", 1) end, 18)
T:SetPropertyTransition("BackgroundTransparency", TweenInfo.new(0))
Samples("time 0", function() T:SetProperty("BackgroundTransparency", 0) end, 3)
-- two rules' transitions
T:SetPropertyTransition("BackgroundTransparency", Linear(0.2))
local D = Instance.new("StyleRule")
D.Selector = "Frame"
D:SetDefaultPropertyTransition(Linear(0.4))
D.Parent = Sheet
Samples("a later rule's default, an earlier rule's named", function() T:SetProperty("BackgroundTransparency", 1) end, 26)
D:SetDefaultPropertyTransition(nil)
D:SetPropertyTransition("BackgroundTransparency", Linear(0.4))
Samples("a later rule's named, an earlier rule's named", function() T:SetProperty("BackgroundTransparency", 0) end, 26)
D:SetPropertyTransition("BackgroundTransparency", nil)
T:SetPropertyTransition("BackgroundTransparency", nil)
T:SetDefaultPropertyTransition(Linear(0.2))
Samples("the rule's own default", function() T:SetProperty("BackgroundTransparency", 1) end, 14)
T:SetDefaultPropertyTransition(nil)
D:SetDefaultPropertyTransition(Linear(0.2))
D:SetPropertyTransition("BackgroundTransparency", Linear(0.4))
Samples("one rule's default and named", function() T:SetProperty("BackgroundTransparency", 0) end, 26)
D:Destroy()
-- entering a rule's reach
local GRule = Instance.new("StyleRule")
GRule.Selector = "#E"
GRule:SetProperty("BackgroundTransparency", 1)
GRule:SetPropertyTransition("BackgroundTransparency", Linear(0.2))
GRule.Parent = Sheet
Settle()
local E = Instance.new("Frame")
E.Name = "E"
Samples("entering the rule's reach", function() E.Parent = Gui end, 14, function() return E:GetStyled("BackgroundTransparency") end)
Samples("renamed into the rule's reach", function()
	E.Name = "E2"
	Settle()
	E.Name = "E"
end, 14, function() return E:GetStyled("BackgroundTransparency") end)
-- values that do not tween
local LR = Instance.new("StyleRule")
LR.Selector = "#L"
LR:SetProperty("Text", "a")
LR:SetProperty("Visible", true)
LR:SetPropertyTransition("Text", Linear(0.2))
LR:SetPropertyTransition("Visible", Linear(0.2))
LR.Parent = Sheet
Settle()
Frames(14)
Samples("text", function() LR:SetProperty("Text", "b") end, 14, function() return L:GetStyled("Text") end)
Samples("a bool", function() LR:SetProperty("Visible", false) end, 14, function() return L:GetStyled("Visible") end)
-- other types
T:SetPropertyTransition("BackgroundColor3", Linear(0.2))
T:SetProperty("BackgroundColor3", Color3.new(0, 0, 0))
Settle()
Frames(14)
Samples("a Color3", function() T:SetProperty("BackgroundColor3", Color3.new(1, 0.5, 0)) end, 14, function()
	local C = F:GetStyled("BackgroundColor3")
	return string.format("%.3f,%.3f", C.R, C.G)
end)
T:SetPropertyTransition("Size", Linear(0.2))
T:SetProperty("Size", UDim2.new(0, 100, 0.5, 0))
Settle()
Frames(14)
Samples("a UDim2", function() T:SetProperty("Size", UDim2.new(0, 205, 0, 50)) end, 14, function()
	local S = F:GetStyled("Size")
	return string.format("%d,%.3f,%d", S.X.Offset, S.Y.Scale, S.Y.Offset)
end)
-- a pseudo-instance's value
local Corner = Instance.new("StyleRule")
Corner.Selector = "#F::UICorner"
Corner:SetProperty("CornerRadius", UDim.new(0, 0))
Corner:SetPropertyTransition("CornerRadius", Linear(0.2))
Corner.Parent = Sheet
Settle()
Frames(14)
Samples("a pseudo-instance's CornerRadius", function() Corner:SetProperty("CornerRadius", UDim.new(0, 12)) end, 14, function()
	local Ok, Radius = pcall(function() return F:GetStyled("CornerRadius", "::UICorner") end)
	return if Ok then tostring(Radius.Offset) else "error"
end)
-- a value the rule stops setting
T:SetPropertyTransition("BackgroundTransparency", Linear(0.2))
T:SetProperty("BackgroundTransparency", 1)
Settle()
Frames(14)
Samples("the rule stops setting it", function() T:SetProperty("BackgroundTransparency", nil) end, 14)
Gui:Destroy()
