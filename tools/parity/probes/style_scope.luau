-- What a StyleLink styles: its parent and the parent's descendants (the parent too: a sheet linked in a Frame styles the
-- Frame), across ScreenGuis when linked in the PlayerGui, nothing outside the data model, nothing in ReplicatedStorage or
-- ServerStorage (of the services: the Workspace, StarterGui, Lighting and Players' PlayerGuis), and only the engine's styled classes (no Part, light or value). Instances moved in and out of a link's
-- reach restyle at the next pass.
local Players = game:GetService("Players")
local LP = Players.LocalPlayer
local Root = if LP then LP:WaitForChild("PlayerGui") else workspace
local Gui = Instance.new("ScreenGui")
Gui.Name = "G"
local F = Instance.new("Frame")
F.Name = "F"
F.Parent = Gui
local Sheet = Instance.new("StyleSheet")
Sheet.Parent = game:GetService("ReplicatedStorage")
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
local Rule = Instance.new("StyleRule")
Rule.Selector = "Frame"
Rule:SetProperty("BackgroundTransparency", 0.5)
Rule.Parent = Sheet
Gui.Parent = Root
local function V(I)
	return P.num(I:GetStyled("BackgroundTransparency"))
end
local Gui2 = Instance.new("ScreenGui")
Gui2.Name = "G2"
local Other = Instance.new("Frame")
Other.Parent = Gui2
Gui2.Parent = Root
Settle()
print("linked in G: F", V(F), "| another gui", V(Other))
Link.Parent = Root
Settle()
print("linked in the gui's parent: F", V(F), "| another gui", V(Other))
Link.Parent = F
local Kid = Instance.new("Frame")
Kid.Parent = F
local Sib = Instance.new("Frame")
Sib.Parent = Gui
Settle()
print("linked in F: F", V(F), "| F's child", V(Kid), "| F's sibling", V(Sib))
Kid.Parent = Gui2
Settle()
print("child moved out", V(Kid))
Kid.Parent = F
Settle()
print("child moved back", V(Kid))
local Deep = Instance.new("Frame")
local Mid = Instance.new("Folder")
Deep.Parent = Mid
Mid.Parent = Kid
Settle()
print("through a Folder", V(Deep))
Link.Parent = Gui
Sib:Destroy()
-- non-GUI instances in reach
local Model = Instance.new("Model")
local Part = Instance.new("Part")
Part.Anchored = true
Part.Position = Vector3.new(0, 500, 0)
Part.Parent = Model
local Light = Instance.new("PointLight")
Light.Parent = Part
local Value = Instance.new("NumberValue")
Value.Parent = Model
local Billboard = Instance.new("BillboardGui")
Billboard.Parent = Part
local BillboardFrame = Instance.new("Frame")
BillboardFrame.Parent = Billboard
local PartLink = Instance.new("StyleLink")
PartLink.StyleSheet = Sheet
PartLink.Parent = Model
local Other2 = Instance.new("StyleRule")
Other2.Selector = "Part, PointLight, NumberValue"
Other2:SetProperties({ Transparency = 0.5, Brightness = 7, Value = 3, Size = Vector3.new(2, 3, 4) })
Other2.Parent = Sheet
Model.Parent = workspace
Settle()
print("a Part", P.num(Part:GetStyled("Transparency")), tostring(Part:GetStyled("Size")), "| a light", P.num(Light:GetStyled("Brightness")),
	"| a value", P.num(Value:GetStyled("Value")), "| a frame in a BillboardGui in the part", V(BillboardFrame))
Model:Destroy()
Other2:Destroy()
-- where a gui is
local Loose = Instance.new("ScreenGui")
local LooseFrame = Instance.new("Frame")
LooseFrame.Parent = Loose
local LooseLink = Instance.new("StyleLink")
LooseLink.StyleSheet = Sheet
LooseLink.Parent = Loose
Settle()
print("outside the data model", V(LooseFrame))
local Places = {}
for _, Name in { "StarterGui", "ReplicatedStorage", "ReplicatedFirst", "Lighting", "SoundService", "Teams", "StarterPack", "StarterPlayer", "Chat",
	"TextChatService", "LocalizationService", "TestService", "MaterialService", "Players", "Workspace" } do
	table.insert(Places, game:GetService(Name))
end
table.insert(Places, Root)
if workspace.CurrentCamera then
	table.insert(Places, workspace.CurrentCamera)
end
if LP then
	table.insert(Places, LP)
end
for _, Where in Places do
	Loose.Parent = Where
	Settle()
	print("a gui in " .. Where.ClassName, V(LooseFrame))
end
if not LP then
	Loose.Parent = game:GetService("ServerStorage")
	Settle()
	print("a gui in ServerStorage", V(LooseFrame))
end
local InFolder = Instance.new("Folder")
InFolder.Parent = workspace
Loose.Parent = InFolder
Settle()
print("a gui in a Folder in the Workspace", V(LooseFrame))
-- a sheet that is outside the data model, in a gui that is outside it
Loose.Parent = nil
InFolder:Destroy()
Loose:Destroy()
Gui2:Destroy()
Gui:Destroy()
Sheet:Destroy()
