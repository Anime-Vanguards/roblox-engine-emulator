-- Nested StyleRules (a StyleRule's child rules): a child's selector merges into its parent's last part unless it starts
-- with a combinator (then it continues the chain), lists multiply, a class or name clashing with the parent's is an error
-- that keeps the child's, an ancestor with an invalid selector disables the child, rules in a Folder in the sheet count,
-- rules elsewhere (under a StyleLink) do not. Where a nested rule falls in the cascade: after its parent, before the
-- parent's later siblings; its own Priority orders it among its siblings only.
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
local All = {}
local function Make(Class, Name, Parent, Tags)
	local I = Instance.new(Class)
	I.Name = Name
	for _, T in Tags or {} do
		I:AddTag(T)
	end
	I.Parent = Parent
	table.insert(All, I)
	return I
end
local A = Make("Frame", "A", Gui, { "T1" })
Make("TextLabel", "L1", A, { "T2" })
local B = Make("Frame", "B", A, { "T1", "T2" })
Make("TextLabel", "L2", B)
Make("TextButton", "Btn", B)
Gui.Parent = Root
local function Matches()
	local Out = {}
	for _, I in All do
		local V = I:GetStyled("BackgroundTransparency")
		if V ~= 0 then
			table.insert(Out, I.Name .. (if V ~= 0.25 then "=" .. P.num(V) else ""))
		end
	end
	return table.concat(Out, ",")
end
local Parent = Instance.new("StyleRule")
Parent.Parent = Sheet
local Child = Instance.new("StyleRule")
Child:SetProperty("BackgroundTransparency", 0.25)
Child.Parent = Parent
for _, ParentSelector in { "Frame", "#A", ".T1", "Frame:Idle", "Frame, TextLabel", "Frame > TextLabel" } do
	Parent.Selector = ParentSelector
	for _, Selector in { ":Idle", "> TextLabel", ">> TextLabel", "TextLabel", "Frame", ".T2", "#B", "> #B", "#A", ">> Frame", "> #B, :Idle",
		", TextLabel", "&:Idle", "" } do
		Child.Selector = Selector
		Settle()
		print(string.format("[%s]{%s} err=[%s] match=%s", ParentSelector, Selector, Child.SelectorError, Matches()))
	end
end
-- an ancestor with an invalid selector, and one with an error that still matches
Parent.Selector = "Frame!!"
Child.Selector = ":Idle"
Settle()
print("parent invalid", Parent.SelectorError, "| child", Child.SelectorError, "| match", Matches())
Parent.Selector = "Frame:Nope"
Settle()
print("parent with a dropped part", Parent.SelectorError, "| child", Child.SelectorError, "| match", Matches())
-- grandchildren
Parent.Selector = "#A"
Child.Selector = "> Frame"
Child:SetProperty("BackgroundTransparency", nil)
local Grand = Instance.new("StyleRule")
Grand.Selector = "> TextLabel"
Grand:SetProperty("BackgroundTransparency", 0.75)
Grand.Parent = Child
Settle()
print("grandchild #A{> Frame{> TextLabel}}", Matches(), "| rules", #Sheet:GetStyleRules(), #Parent:GetStyleRules(), #Child:GetStyleRules())
Parent:Destroy()
-- where a nested rule falls among the sheet's rules
local function R(Selector, Value, In, Priority)
	local Rule = Instance.new("StyleRule")
	Rule.Selector = Selector
	Rule:SetProperty("BackgroundTransparency", Value)
	Rule.Priority = Priority or 0
	Rule.Parent = In
	return Rule
end
local First = R("#A", 0.1, Sheet)
local Nested = R(":Idle", 0.2, First)
Settle()
print("parent then its child", Matches())
local Later = R("#A", 0.3, Sheet)
Settle()
print("a later sibling after the nested rule", Matches())
Nested.Priority = 10
Settle()
print("nested Priority 10", Matches())
First.Priority = 1
Settle()
print("parent Priority 1 (nested 10)", Matches())
Nested.Priority = 0
First.Priority = 0
Later.Priority = -1
Settle()
print("later sibling Priority -1", Matches())
local Second = R(":Idle", 0.4, First)
Settle()
print("two nested rules", Matches())
Second.Priority = -1
Settle()
print("second nested Priority -1", Matches())
First:Destroy()
Later:Destroy()
-- a rule in a Folder in the sheet, one under the StyleLink, one under a Folder under a rule
local Folder = Instance.new("Folder")
Folder.Parent = Sheet
R("#L1", 0.5, Folder)
R("#L2", 0.5, Link)
local Holder = R("#A", 0.6, Sheet)
local Inner = Instance.new("Folder")
Inner.Parent = Holder
R("> TextLabel", 0.7, Inner)
Settle()
local Names = {}
for _, Rule in Sheet:GetStyleRules() do
	table.insert(Names, Rule.Selector)
end
print("folder rules", Matches(), "| sheet rules", table.concat(Names, " ; "), "| holder rules", #Holder:GetStyleRules())
Gui:Destroy()
