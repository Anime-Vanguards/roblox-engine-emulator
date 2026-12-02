-- Which style signals fire when an instance's link changes and it stays in reach: its link's sheet changing to another valid sheet,
-- another link taking it (a link of its own, a move under another link), with the values alike or not; and what a transition does
-- there. StyledPropertiesChanged fires at each restyle; GetStyledPropertyChangedSignal(p) for the values that changed, and for
-- every connected p only when the instance enters or leaves every link's reach.
local Players = game:GetService("Players")
local LP = Players.LocalPlayer
local Root = if LP then LP:WaitForChild("PlayerGui") else workspace
local function Frames(N)
	for _ = 1, N do
		task.wait()
	end
end
local function Sheet(Name, Rotation)
	local S = Instance.new("StyleSheet")
	S.Name = Name
	local RA = Instance.new("StyleRule")
	RA.Selector = "#A"
	RA:SetProperties({ BackgroundTransparency = 0.5, Rotation = Rotation })
	RA.Parent = S
	local RB = Instance.new("StyleRule")
	RB.Selector = "#B"
	RB:SetProperty("LayoutOrder", 3)
	RB.Parent = S
	return S
end
local Gui = Instance.new("ScreenGui")
Gui.Name = "G"
local Gui2 = Instance.new("ScreenGui")
Gui2.Name = "G2"
local A = Instance.new("Frame")
A.Name = "A"
A.Parent = Gui
local B = Instance.new("Frame")
B.Name = "B"
B.Parent = A
local S1, S2, S3 = Sheet("S1", 10), Sheet("S2", 20), Sheet("S3", 10)
S1.Parent = Gui
S2.Parent = Gui
S3.Parent = Gui
local L1 = Instance.new("StyleLink")
L1.StyleSheet = S1
L1.Parent = Gui
local L4 = Instance.new("StyleLink")
L4.StyleSheet = S3
L4.Parent = Gui2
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
	Frames(2)
end
Gui.Parent = Root
Gui2.Parent = Root
Settle()
local Counts = {}
local Order = {}
local function Count(Key)
	Counts[Key] = (Counts[Key] or 0) + 1
end
for _, Entry in { { A, { "BackgroundTransparency", "Rotation", "Size", "ZIndex" } }, { B, { "LayoutOrder", "Size" } } } do
	local I = Entry[1]
	table.insert(Order, I.Name .. ".spc")
	I.StyledPropertiesChanged:Connect(function() Count(I.Name .. ".spc") end)
	for _, Prop in Entry[2] do
		table.insert(Order, I.Name .. "." .. Prop)
		I:GetStyledPropertyChangedSignal(Prop):Connect(function() Count(I.Name .. "." .. Prop) end)
	end
end
local function Case(Label, Change)
	table.clear(Counts)
	Change()
	Settle()
	local Parts = {}
	for _, Key in Order do
		table.insert(Parts, Key .. "=" .. (Counts[Key] or 0))
	end
	print(Label, "|", table.concat(Parts, " "), "| A rot", P.num(A:GetStyled("Rotation")), "B lo", B:GetStyled("LayoutOrder"))
end
Case("same link, a sheet alike", function() L1.StyleSheet = S3 end)
Case("same link, a sheet with another Rotation", function() L1.StyleSheet = S2 end)
Case("same link, back to S1", function() L1.StyleSheet = S1 end)
local L2 = Instance.new("StyleLink")
L2.StyleSheet = S3
Case("another link in A, a sheet alike", function() L2.Parent = A end)
Case("that link gone", function() L2.Parent = nil end)
local L3 = Instance.new("StyleLink")
L3.StyleSheet = S1
Case("another link in A, the same sheet", function() L3.Parent = A end)
Case("that link's sheet set alike", function() L3.StyleSheet = S3 end)
Case("that link destroyed", function() L3:Destroy() end)
Case("A moved under another link, a sheet alike", function() A.Parent = Gui2 end)
Case("A moved back", function() A.Parent = Gui end)
local L5 = Instance.new("StyleLink")
L5.StyleSheet = S2
Case("another link in A, another Rotation", function() L5.Parent = A end)
Case("that link gone again", function() L5.Parent = nil end)
Case("the link's sheet removed", function() L1.StyleSheet = nil end)
Case("the link's sheet set", function() L1.StyleSheet = S1 end)
Case("a rule's same values set", function() S1:GetStyleRules()[1]:SetProperties({ BackgroundTransparency = 0.5, Rotation = 10 }) end)
-- a transition (0.5 s, linear, 10 to 90) across a link change: where the first samples are
local function TSheet(Rotation)
	local S = Instance.new("StyleSheet")
	local R = Instance.new("StyleRule")
	R.Selector = "#T"
	R:SetProperty("Rotation", Rotation)
	R:SetPropertyTransition("Rotation", TweenInfo.new(0.5, Enum.EasingStyle.Linear))
	R.Parent = S
	S.Parent = Gui
	return S
end
local S10, S90 = TSheet(10), TSheet(90)
local Holder = Instance.new("Frame")
Holder.Name = "Holder"
Holder.Parent = Gui
local HolderLink = Instance.new("StyleLink")
HolderLink.StyleSheet = S10
HolderLink.Parent = Holder
local T = Instance.new("Frame")
T.Name = "T"
T.Parent = Holder
Settle()
local function Where(From, To)
	local Now = T:GetStyled("Rotation")
	if math.abs(Now - From) < 1e-3 then
		return "start"
	elseif math.abs(Now - To) < 1e-3 then
		return "end"
	end
	return "moving"
end
local function Sample(Label, From, To)
	local Seen = {}
	for _ = 1, 4 do
		task.wait()
		table.insert(Seen, Where(From, To))
	end
	Frames(40)
	print("transition", Label, table.concat(Seen, ","), "| then", Where(From, To))
end
HolderLink.StyleSheet = S90
Sample("the link's sheet changed", 10, 90)
local Own = Instance.new("StyleLink")
Own.StyleSheet = S10
Own.Parent = T
Sample("a link of its own", 90, 10)
Own:Destroy()
Sample("that link gone", 10, 90)
local Outer = Instance.new("Frame")
Outer.Parent = Gui
local OuterLink = Instance.new("StyleLink")
OuterLink.StyleSheet = S10
OuterLink.Parent = Outer
Settle()
T.Parent = Outer
Sample("moved under another link", 90, 10)
Gui:Destroy()
Gui2:Destroy()
