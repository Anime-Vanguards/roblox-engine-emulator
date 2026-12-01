-- parity: device=phone
-- StyleQuery's device conditions on a phone (a touch screen, 844 x 390): the facts they compare (UserInputService.PreferredInput,
-- GuiService.ViewportDisplaySize, PreferredTextSize and ReducedMotionEnabled), which queries of each item hold, and a rule each
-- gates. (Measured on roblox-sim 0.747 clients beside this one: a gamepad's PreferredInput reads Gamepad and a keyboard and
-- mouse's KeyboardAndMouse, the queries following it; ViewportDisplaySize reads Small on every screen tried, headless 1 x 1 to
-- 1920 x 1080 and rendered 800 x 600 to 1600 x 900, Studio's display-size API being off.)
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local GS = game:GetService("GuiService")
local Root = Players.LocalPlayer:WaitForChild("PlayerGui")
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
local Tick = 0
local function Settle()
	Tick += 1
	SentinelRule:SetProperty("LayoutOrder", Tick)
	local Frames = 0
	repeat
		task.wait()
		Frames += 1
	until Sentinel:GetStyled("LayoutOrder") == Tick or Frames > 30
	task.wait()
end
local F = Instance.new("Frame")
F.Name = "F"
F.Size = UDim2.fromOffset(100, 50)
F.Parent = Gui
-- (each condition's rules set a property of their own to the item's place in its list: the active one's shows)
local Queries = {}
local Styled = { PreferredInput = "LayoutOrder", ViewportDisplaySize = "ZIndex", PreferredTextSize = "Rotation", ReducedMotionEnabled = "SelectionOrder" }
local Placed = {}
local function Query(Name, Key, Value)
	local Q = Instance.new("StyleQuery")
	Q.Name = Name
	Q:SetCondition(Key, Value)
	Q.Parent = F
	table.insert(Queries, Q)
	Placed[Key] = (Placed[Key] or 0) + 1
	local Rule = Instance.new("StyleRule")
	Rule.Selector = "#F@" .. Name
	Rule:SetProperty(Styled[Key], Placed[Key])
	Rule.Parent = Sheet
end
for _, Item in Enum.PreferredInput:GetEnumItems() do
	Query("Input" .. Item.Name, "PreferredInput", Item)
end
for _, Item in Enum.DisplaySize:GetEnumItems() do
	Query("Display" .. Item.Name, "ViewportDisplaySize", Item)
end
for _, Item in Enum.PreferredTextSize:GetEnumItems() do
	Query("Text" .. Item.Name, "PreferredTextSize", Item)
end
Query("ReducedOn", "ReducedMotionEnabled", true)
Query("ReducedOff", "ReducedMotionEnabled", false)
Gui.Parent = Root
Settle()
Settle()
print("device", UIS.PreferredInput, GS.ViewportDisplaySize, GS.PreferredTextSize, GS.ReducedMotionEnabled)
print("inputs touch", UIS.TouchEnabled, "keyboard", UIS.KeyboardEnabled, "mouse", UIS.MouseEnabled, "gamepad", UIS.GamepadEnabled)
local Active = {}
for _, Q in Queries do
	if Q.IsActive then
		table.insert(Active, Q.Name)
	end
end
print("active", table.concat(Active, " "))
print("styled LayoutOrder", F:GetStyled("LayoutOrder"), "ZIndex", F:GetStyled("ZIndex"), "Rotation", F:GetStyled("Rotation"), "SelectionOrder",
	F:GetStyled("SelectionOrder"))
Gui:Destroy()
