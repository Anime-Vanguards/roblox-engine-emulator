-- Which rule wins. A sheet's rule list (GetStyleRules) is its rules ordered by Priority, then by when each entered the
-- list; the last rule that sets a property wins, whatever its selector (no specificity). InsertStyleRule(rule, n) sets the
-- rule's Priority to n and parents it; SetStyleRules unparents the rules the sheet had (with a warning) and parents the
-- given ones, and a given rule that was already the sheet's leaves the list though it stays a child. A sheet's own rules
-- beat those of the sheets it derives from; derives are ordered as rules are (Priority, then entry); SetDerives replaces
-- the StyleDerives with new ones whose Priority is their index. Links: the inner link's sheet beats an outer one's; of two
-- links under one parent, the first's wins. A sheet outside the data model styles nothing.
local Players = game:GetService("Players")
local LP = Players.LocalPlayer
local Root = if LP then LP:WaitForChild("PlayerGui") else workspace
local Gui = Instance.new("ScreenGui")
Gui.Name = "G"
local A = Instance.new("Frame")
A.Name = "A"
A:AddTag("T1")
A.Parent = Gui
local Inner = Instance.new("Frame")
Inner.Name = "Inner"
Inner.Parent = A
local Sheet = Instance.new("StyleSheet")
Sheet.Name = "S1"
Sheet.Parent = Gui
local Link = Instance.new("StyleLink")
Link.Name = "Link"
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
local Warnings = {}
game:GetService("LogService").MessageOut:Connect(function(Text)
	if string.find(Text, "Style", 1, true) then
		table.insert(Warnings, Text)
	end
end)
local function V(I)
	return P.num(I:GetStyled("BackgroundTransparency"))
end
local function R(Name, Selector, Value, Parent)
	local Rule = Instance.new("StyleRule")
	Rule.Name = Name
	Rule.Selector = Selector
	Rule:SetProperty("BackgroundTransparency", Value)
	if Parent then
		Rule.Parent = Parent
	end
	return Rule
end
local function Names(List)
	local Out = {}
	for _, I in List do
		table.insert(Out, I.Name .. (if I:IsA("StyleRule") or I:IsA("StyleDerive") then "/" .. I.Priority else ""))
	end
	return table.concat(Out, ",")
end
local Changes = 0
Sheet.StyleRulesChanged:Connect(function() Changes += 1 end)
-- order and Priority
local R1 = R("R1", "Frame", 0.1, Sheet)
local R2 = R("R2", "Frame", 0.2, Sheet)
Settle()
print("two equal rules", V(A), Names(Sheet:GetStyleRules()), "changes", Changes)
R1.Priority = 1
Settle()
print("R1 Priority 1", V(A), Names(Sheet:GetStyleRules()))
R1.Priority = -1
Settle()
print("R1 Priority -1", V(A), Names(Sheet:GetStyleRules()))
R1.Priority = 0
R1.Parent = nil
R1.Parent = Sheet
Settle()
print("R1 parented again", V(A), Names(Sheet:GetStyleRules()))
R1.Name = "Z1"
Settle()
print("R1 renamed", V(A), Names(Sheet:GetStyleRules()))
R1.Name = "R1"
print("Index", P.try(function() return (R1 :: any).Index end))
-- no specificity
R2:Destroy()
local RId = R("RId", "#A", 0.3, Sheet)
local RTag = R("RTag", ".T1", 0.4, Sheet)
Settle()
print("Frame, #A, .T1", V(A))
RId.Parent = nil
RId.Parent = Sheet
Settle()
print("Frame, .T1, #A", V(A))
R1.Parent = nil
R1.Parent = Sheet
Settle()
print(".T1, #A, Frame", V(A))
local RDeep = R("RDeep", "ScreenGui > Frame", 0.5, Sheet)
Settle()
print("..., ScreenGui > Frame", V(A))
RId:Destroy()
RTag:Destroy()
RDeep:Destroy()
-- InsertStyleRule
Sheet:ClearAllChildren()
Changes = 0
local Rules = {}
for Index = 1, 3 do
	Rules[Index] = R("A" .. Index, "#A", Index / 10, Sheet)
end
task.wait()
print("three rules", Names(Sheet:GetStyleRules()), "changes", Changes)
Changes = 0
local A4 = R("A4", "#A", 0.4)
print("insert new at 0", P.try(function() Sheet:InsertStyleRule(A4, 0) end), Names(Sheet:GetStyleRules()), "parent", A4.Parent.Name)
local A5 = R("A5", "#A", 0.5)
print("insert new at 2", P.try(function() Sheet:InsertStyleRule(A5, 2) end), Names(Sheet:GetStyleRules()))
for _, N in { 4, 1, 100, -5, 0 } do
	Sheet:InsertStyleRule(Rules[1], N)
	print("insert A1 at " .. N, Names(Sheet:GetStyleRules()), "children", Names(Sheet:GetChildren()))
end
task.wait()
print("changes", Changes)
Settle()
print("after inserts", V(A))
Rules[2].Parent = nil
print("A2 out", Names(Sheet:GetStyleRules()))
Rules[2].Parent = Sheet
print("A2 back", Names(Sheet:GetStyleRules()))
print("insert errors", P.try(function() Sheet:InsertStyleRule(nil, 0) end), P.try(function() Sheet:InsertStyleRule(SentinelSheet :: any, 0) end),
	P.try(function() Sheet:InsertStyleRule(A4, nil :: any) end))
local Moved = R("Moved", "#A", 0.9, SentinelSheet)
Sheet:InsertStyleRule(Moved, 0)
print("insert another sheet's rule", Moved.Parent.Name, Names(Sheet:GetStyleRules()), "sentinel sheet", #SentinelSheet:GetStyleRules())
-- SetStyleRules
table.clear(Warnings)
local New1, New2 = R("N1", "#A", 0.61), R("N2", "#A", 0.62)
print("set new", P.try(function() Sheet:SetStyleRules({ New1, New2 }) end), Names(Sheet:GetStyleRules()), "children", Names(Sheet:GetChildren()),
	"A1 parent", tostring(Rules[1].Parent))
Settle()
print("after set new", V(A), "| warn", table.concat(Warnings, " ; "))
table.clear(Warnings)
local New3 = R("N3", "#A", 0.63)
print("set old + new", P.try(function() Sheet:SetStyleRules({ New1, New3 }) end), Names(Sheet:GetStyleRules()), "children", Names(Sheet:GetChildren()),
	"N2 parent", tostring(New2.Parent))
Settle()
print("after set old + new", V(A), "| warn", table.concat(Warnings, " ; "))
print("set errors", P.try(function() Sheet:SetStyleRules({ New3, nil, New1 } :: any) end), P.try(function() Sheet:SetStyleRules({ SentinelSheet } :: any) end),
	P.try(function() Sheet:SetStyleRules({ workspace } :: any) end), P.try(function() Sheet:SetStyleRules(5 :: any) end))
table.clear(Warnings)
print("set empty", P.try(function() Sheet:SetStyleRules({}) end), Names(Sheet:GetStyleRules()), "children", Names(Sheet:GetChildren()))
Settle()
print("after set empty", V(A), "| warn", table.concat(Warnings, " ; "))
Sheet:ClearAllChildren()
-- StyleDerive
local Base = Instance.new("StyleSheet")
Base.Name = "Base"
Base.Parent = Gui
R("BaseFrame", "Frame", 0.11, Base)
local Derive = Instance.new("StyleDerive")
Derive.StyleSheet = Base
Derive.Parent = Sheet
Settle()
print("derive only", V(A), Names(Sheet:GetDerives()))
local Own = R("Own", "Frame", 0.22, Sheet)
Settle()
print("own and derived", V(A))
Base.BaseFrame.Priority = 10
Settle()
print("derived rule Priority 10", V(A))
Base.BaseFrame.Priority = 0
Own:Destroy()
local Base2 = Instance.new("StyleSheet")
Base2.Name = "Base2"
Base2.Parent = Gui
R("Base2Frame", "Frame", 0.33, Base2)
R("Base2Inner", "#Inner", 0.44, Base2)
local Derive2 = Instance.new("StyleDerive")
Derive2.StyleSheet = Base2
Derive2.Parent = Sheet
Settle()
print("derives Base, Base2", V(A), V(Inner), Names(Sheet:GetDerives()))
Derive.Priority = 5
Settle()
print("Base's derive Priority 5", V(A), Names(Sheet:GetDerives()))
Derive.Priority = 0
Derive.Parent = nil
Derive.Parent = Sheet
Settle()
print("Base's derive parented again", V(A), Names(Sheet:GetDerives()))
print("SetDerives", P.try(function() Sheet:SetDerives({ Base2, Base }) end), Names(Sheet:GetDerives()), "children", Names(Sheet:GetChildren()))
Settle()
print("after SetDerives{Base2, Base}", V(A))
print("SetDerives errors", P.try(function() Sheet:SetDerives({ workspace } :: any) end), P.try(function() Sheet:SetDerives(5 :: any) end))
for _, C in Sheet:GetChildren() do
	C:Destroy()
end
-- chains and cycles
local D = Instance.new("StyleDerive")
D.StyleSheet = Base
D.Parent = Sheet
local Back = Instance.new("StyleDerive")
Back.StyleSheet = Base2
Back.Parent = Base
Settle()
print("chain S1 > Base > Base2", V(A), V(Inner))
local Cycle = Instance.new("StyleDerive")
Cycle.StyleSheet = Sheet
Cycle.Parent = Base2
R("S1Inner", "#Inner", 0.55, Sheet)
Settle()
print("cycle Base2 > S1", V(A), V(Inner))
Cycle:Destroy()
Back:Destroy()
D:Destroy()
Sheet:ClearAllChildren()
-- links
R("S1Frame", "Frame", 0.9, Sheet)
local LinkB = Instance.new("StyleLink")
LinkB.Name = "LinkB"
LinkB.StyleSheet = Base
LinkB.Parent = Gui
Settle()
print("links S1 then Base", V(A))
Link.Parent = nil
Link.Parent = Gui
Settle()
print("links Base then S1", V(A))
local LinkC = Instance.new("StyleLink")
LinkC.StyleSheet = Base2
LinkC.Parent = Gui
Settle()
print("links Base, S1, Base2", V(A))
LinkB:Destroy()
LinkC:Destroy()
local InnerLink = Instance.new("StyleLink")
InnerLink.StyleSheet = Base2
InnerLink.Parent = A
Settle()
print("outer S1 and Base2 linked in A", V(A), V(Inner))
InnerLink.StyleSheet = Sheet
Settle()
print("S1 linked in the gui and in A", V(A), V(Inner))
InnerLink:Destroy()
-- where the sheet is
local Loose = Instance.new("StyleSheet")
R("Loose", "Frame", 0.66, Loose)
Link.StyleSheet = Loose
Settle()
print("sheet outside the data model", V(A))
for _, Where in { game:GetService("ReplicatedStorage"), game:GetService("ServerStorage"), workspace, Gui } do
	Loose.Parent = Where
	Settle()
	print("sheet in " .. Where.Name, V(A))
end
Link.StyleSheet = nil
Settle()
print("link without a sheet", V(A))
Link.StyleSheet = Sheet
Loose:Destroy()
Settle()
print("link to S1 again", V(A))
Gui:Destroy()
