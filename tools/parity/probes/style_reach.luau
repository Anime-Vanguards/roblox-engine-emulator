-- Which link styles an instance when several could, and what a cascade takes from where: a link nearer the instance
-- against one further up (does the outer sheet still style what the inner one leaves alone?), a link with no sheet or a
-- sheet outside the data model in between, two links under one parent, a selector part above the link's parent, a sheet
-- derived twice through two paths, a token two derived sheets both hold, a derived sheet outside the data model. Then
-- GuiState below an object that is not Interactable or not Visible. Printed: each Frame's GetStyled BackgroundTransparency
-- (bt) and BorderSizePixel (bsp).
local Players = game:GetService("Players")
local LP = Players.LocalPlayer
local Root = if LP then LP:WaitForChild("PlayerGui") else workspace
local Gui = Instance.new("ScreenGui")
Gui.Name = "G"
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
local function Sheet(Name, Selector, Props)
	local S = Instance.new("StyleSheet")
	S.Name = Name
	local R = Instance.new("StyleRule")
	R.Name = Name .. "Rule"
	R.Selector = Selector
	R:SetProperties(Props)
	R.Parent = S
	S.Parent = Gui
	return S, R
end
local function Link(Sheet, Parent, Name)
	local L = Instance.new("StyleLink")
	L.Name = Name or "Link"
	L.StyleSheet = Sheet
	L.Parent = Parent
	return L
end
local function Frame(Name, Parent)
	local F = Instance.new("Frame")
	F.Name = Name
	F.Parent = Parent
	return F
end
local function V(F)
	return string.format("%s bt=%s bsp=%s", F.Name, P.num(F:GetStyled("BackgroundTransparency")), P.num(F:GetStyled("BorderSizePixel")))
end
local Outer = Sheet("Outer", "Frame", { BackgroundTransparency = 0.5 })
local Inner = Sheet("Inner", "Frame", { BorderSizePixel = 3 })
local A = Frame("A", Gui)
local Kid = Frame("Kid", A)
local B = Frame("B", Gui)
Gui.Parent = Root
local OuterLink = Link(Outer, Gui, "OuterLink")
Settle()
print("outer link only", V(A), "|", V(Kid), "|", V(B))
local InnerLink = Link(Inner, A, "InnerLink")
Settle()
print("an inner link to a sheet that sets another property", V(A), "|", V(Kid), "|", V(B))
InnerLink.StyleSheet = nil
Settle()
print("an inner link with no sheet", V(A), "|", V(Kid))
local Loose = Instance.new("StyleSheet")
local LooseRule = Instance.new("StyleRule")
LooseRule.Selector = "Frame"
LooseRule:SetProperty("BorderSizePixel", 7)
LooseRule.Parent = Loose
InnerLink.StyleSheet = Loose
Settle()
print("an inner link to a sheet outside the data model", V(A), "|", V(Kid))
InnerLink:Destroy()
-- two links under one parent, each to a sheet that sets one property
local Second = Link(Inner, Gui, "Second")
Settle()
print("links Outer then Inner", V(B))
OuterLink.Parent = nil
OuterLink.Parent = Gui
Settle()
print("links Inner then Outer", V(B))
Second.StyleSheet = nil
Settle()
print("links (no sheet) then Outer", V(B))
Second.StyleSheet = Loose
Settle()
print("links (sheet outside) then Outer", V(B))
Second:Destroy()
Settle()
print("Outer alone again", V(B))
-- a selector part above the link's parent
OuterLink.Parent = A
local Rule = Outer.OuterRule
for _, Selector in { "ScreenGui > Frame", "ScreenGui >> Frame", "ScreenGui Frame", "> Frame", "#A > Frame", "#A" } do
	Rule.Selector = Selector
	Settle()
	print("linked in A, selector " .. Selector, V(A), "|", V(Kid))
end
Rule.Selector = "Frame"
OuterLink.Parent = Gui
-- a sheet derived through two paths: S derives D1 then D2, both derive C
local C = Sheet("C", "Frame", { BackgroundTransparency = 0.1 })
local D1 = Sheet("D1", "Frame", { BackgroundTransparency = 0.2 })
local D2 = Instance.new("StyleSheet")
D2.Name = "D2"
D2.Parent = Gui
local S = Instance.new("StyleSheet")
S.Name = "S"
S.Parent = Gui
D1:SetDerives({ C })
D2:SetDerives({ C })
S:SetDerives({ D1, D2 })
OuterLink.StyleSheet = S
Settle()
print("S derives D1 (0.2) and D2, both derive C (0.1)", V(B))
-- a token two derived sheets hold
local TokenRule = Instance.new("StyleRule")
TokenRule.Selector = "Frame"
TokenRule:SetProperty("BorderSizePixel", "$Width")
TokenRule.Parent = S
D1:SetAttribute("Width", 4)
D2:SetAttribute("Width", 5)
Settle()
print("token on D1 (4) and D2 (5)", V(B))
C:SetAttribute("Width", 6)
D1:SetAttribute("Width", nil)
D2:SetAttribute("Width", nil)
Settle()
print("token on C (6) only", V(B))
-- a derived sheet outside the data model
local Away = Instance.new("StyleSheet")
local AwayRule = Instance.new("StyleRule")
AwayRule.Selector = "Frame"
AwayRule:SetProperty("BorderSizePixel", 9)
AwayRule.Parent = Away
S:SetDerives({ Away })
Settle()
print("derives a sheet outside the data model (9)", V(B))
-- GuiState below an object that is not Interactable or not Visible
OuterLink.StyleSheet = Outer
local StateRule = Instance.new("StyleRule")
StateRule.Selector = ":NonInteractable"
StateRule:SetProperty("BorderSizePixel", 8)
StateRule.Parent = Outer
local Off = Frame("Off", Gui)
local OffKid = Instance.new("TextLabel")
OffKid.Name = "OffKid"
OffKid.Parent = Off
local Hidden = Frame("Hidden", Gui)
local HiddenKid = Instance.new("TextButton")
HiddenKid.Name = "HiddenKid"
HiddenKid.Parent = Hidden
Off.Interactable = false
Hidden.Visible = false
HiddenKid.Interactable = false
Settle()
local function State(O)
	return string.format("%s %s bsp=%s", O.Name, O.GuiState.Name, P.num(O:GetStyled("BorderSizePixel")))
end
print("states", State(Off), "|", State(OffKid), "|", State(Hidden), "|", State(HiddenKid))
Hidden.Visible = true
print("shown again", State(HiddenKid))
HiddenKid.Visible = false
print("hidden itself", State(HiddenKid))
HiddenKid.Visible = true
Off.Interactable = true
OffKid.Interactable = false
Off.Visible = false
print("a hidden parent, the object not Interactable", State(Off), "|", State(OffKid))
-- Changed "GuiState" below an object whose Interactable changes, and its order beside Interactable's own
local Top = Frame("Top", Gui)
local Child = Instance.new("TextButton")
Child.Name = "Child"
Child.Parent = Top
local Deep = Instance.new("TextLabel")
Deep.Name = "Deep"
Deep.Parent = Child
local Counts, Order = {}, {}
for _, O in { Top, Child, Deep } do
	Counts[O] = 0
	O:GetPropertyChangedSignal("GuiState"):Connect(function() Counts[O] += 1 end)
	O.Changed:Connect(function(Name)
		if Name == "GuiState" or Name == "Interactable" then
			table.insert(Order, O.Name .. "." .. Name)
		end
	end)
end
local function Flip(Label)
	table.clear(Order)
	for O in Counts do
		Counts[O] = 0
	end
	Top.Interactable = false
	task.wait()
	Top.Interactable = true
	task.wait()
	print(Label, Counts[Top], Counts[Child], Counts[Deep], table.concat(Order, ","))
end
Flip("events of the parent's Interactable off and on")
Child.Interactable = false
task.wait()
Flip("the child not Interactable itself")
Gui:Destroy()
