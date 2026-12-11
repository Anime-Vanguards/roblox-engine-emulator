-- GuiState without input (a headless client, a server): every GuiObject is Idle, and NonInteractable while its Interactable
-- is false (Changed fires "GuiState" at the write); :Idle and :NonInteractable rules follow at the next pass. Hover and
-- Press need input (the r-interface input kit: probes/input). A non-GuiObject has no state, and no state selector matches it.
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
local Objects = {}
for _, Class in { "Frame", "TextLabel", "TextButton", "TextBox", "ImageButton", "ScrollingFrame", "CanvasGroup" } do
	local O = Instance.new(Class)
	O.Name = Class
	O.Parent = Gui
	table.insert(Objects, O)
end
local Corner = Instance.new("UICorner")
Corner.Parent = Objects[1]
local Rule = Instance.new("StyleRule")
Rule.Selector = ":Idle"
Rule:SetProperty("BackgroundTransparency", 0.25)
Rule.Parent = Sheet
local Off = Instance.new("StyleRule")
Off.Selector = ":NonInteractable"
Off:SetProperty("BackgroundTransparency", 0.75)
Off.Parent = Sheet
local CornerRule = Instance.new("StyleRule")
CornerRule.Selector = "UICorner:Idle"
CornerRule:SetProperty("CornerRadius", UDim.new(0, 5))
CornerRule.Parent = Sheet
local Log = {}
for _, O in Objects do
	O.Changed:Connect(function(Name)
		if Name == "GuiState" then
			table.insert(Log, O.Name .. " " .. O.GuiState.Name)
		end
	end)
end
Gui.Parent = Root
Settle()
local function States(Label)
	local Out = {}
	for _, O in Objects do
		table.insert(Out, string.format("%s=%s/%s", O.Name, O.GuiState.Name, P.num(O:GetStyled("BackgroundTransparency"))))
	end
	print(Label, table.concat(Out, " "), "| UICorner", tostring(Corner:GetStyled("CornerRadius")), "| events", table.concat(Log, ","))
	table.clear(Log)
end
States("start")
for _, O in Objects do
	O.Interactable = false
end
States("Interactable false, before a pass")
task.wait()
States("Interactable false, a frame later")
Settle()
States("Interactable false")
Objects[3].Visible = false
Objects[3].Interactable = true
Settle()
States("one hidden and interactable")
for _, O in Objects do
	O.Interactable = true
	O.Visible = true
	O.Active = true
end
Settle()
States("Active true")
print("GuiState write", P.try(function() (Objects[1] :: any).GuiState = Enum.GuiState.Hover end), P.try(function() return Corner.GuiState end))
Gui:Destroy()
