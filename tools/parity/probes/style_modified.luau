-- A script's own value and a style: a property reads its own value, never the styled one. GetStyled reads the own value
-- when it differs from the property's default (a direct write of the default is no override, and IsPropertyModified is
-- false for it), else the styled value. ResetPropertyToDefault gives the property back to the style. A clone copies own
-- values, never styled ones.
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
Gui.Parent = Root
local Rule = Instance.new("StyleRule")
Rule.Selector = ".S"
Rule:SetProperties({ BackgroundTransparency = 0.4, Text = "styled", BackgroundColor3 = Color3.new(1, 0, 0), Visible = false, ZIndex = 5 })
Rule.Parent = Sheet
local function Report(Label, I)
	print(Label, "| own", P.num(I.BackgroundTransparency), "styled", P.num(I:GetStyled("BackgroundTransparency")), "modified", I:IsPropertyModified("BackgroundTransparency"),
		"| Text", I.Text, I:GetStyled("Text"), I:IsPropertyModified("Text"), "| Visible", I.Visible, I:GetStyled("Visible"), I:IsPropertyModified("Visible"),
		"| ZIndex", I.ZIndex, I:GetStyled("ZIndex"), I:IsPropertyModified("ZIndex"))
end
local function New(Name)
	local L = Instance.new("TextLabel")
	L.Name = Name
	L:AddTag("S")
	return L
end
local Plain = New("Plain")
Plain.Parent = Gui
Settle()
Report("untouched", Plain)
local Written = New("Written")
Written.BackgroundTransparency = 0
Written.Text = "Label"
Written.Visible = true
Written.ZIndex = 1
Written.Parent = Gui
Settle()
Report("the defaults written", Written)
local Own = New("Own")
Own.BackgroundTransparency = 0.9
Own.Text = "mine"
Own.Visible = false
Own.ZIndex = 2
Own.Parent = Gui
Settle()
Report("own values", Own)
Own.BackgroundTransparency = 0
Own.Text = "Label"
Own.ZIndex = 1
Report("own values, then the defaults written (before a pass)", Own)
Settle()
Report("own values, then the defaults written", Own)
Own.BackgroundTransparency = 0.4
Settle()
Report("own value equal to the styled one", Own)
Own:ResetPropertyToDefault("BackgroundTransparency")
Report("reset (before a pass)", Own)
Settle()
Report("reset", Own)
-- a property whose default differs between classes
local Button = Instance.new("TextButton")
Button.Name = "Button"
Button:AddTag("S")
Button.Parent = Gui
Settle()
print("button", tostring(Button.BackgroundColor3), tostring(Button:GetStyled("BackgroundColor3")), Button:IsPropertyModified("BackgroundColor3"))
Button.BackgroundColor3 = Color3.new(1, 1, 1)
Settle()
print("button written white", tostring(Button:GetStyled("BackgroundColor3")), Button:IsPropertyModified("BackgroundColor3"))
-- clones
local Copy = Own:Clone()
Copy.Name = "Copy"
print("clone of a styled label", P.num(Copy.BackgroundTransparency), Copy:IsPropertyModified("BackgroundTransparency"), Copy.Text, Copy.Visible)
Copy.Parent = Gui
Settle()
Report("clone in reach", Copy)
local Away = Plain:Clone()
Away:RemoveTag("S")
Away.Name = "Away"
Away.Parent = Gui
Settle()
Report("clone of an untouched styled label, untagged", Away)
-- reading a styled property the usual ways
print("reads", P.num(Plain.BackgroundTransparency), P.num(Plain["BackgroundTransparency"]), P.try(function() return P.num(Plain:GetAttribute("BackgroundTransparency")) end))
Gui:Destroy()
