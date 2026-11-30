-- Which instances a StyleRule's selector matches and what SelectorError says: class names (case, superclasses), tags,
-- names, states, query references, combinators, lists, whitespace, ignored property comparators and invalid forms. A
-- selector's error and its matches change at the style pass after the write (Settle), not at the write. A part whose
-- meaning is wrong (an unknown class or state, two classes or names) is dropped with an error and the rest still matches;
-- a syntax error matches nothing. Printed per selector: the error before the pass, the error after it and the names of the
-- instances it styles (BackgroundTransparency 0.25).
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
-- a sentinel with a sheet of its own: Settle() waits for the pass that takes every change made before it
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
local A = Make("Frame", "A", Gui, { "T1", "a-b" })
Make("TextLabel", "L1", A, { "T2", "2x" })
local B = Make("Frame", "B", A, { "T1", "T2" })
Make("TextLabel", "L2", B)
Make("TextButton", "Btn", B)
Make("ImageLabel", "Img", A)
Make("TextButton", "Top", Gui, { "T2", "a_b" })
local S = Make("ScrollingFrame", "S", Gui)
Make("Frame", "C", S)
local Fold = Instance.new("Folder")
Fold.Name = "Fold"
Fold.Parent = Gui
Make("Frame", "D", Fold)
Make("ImageButton", "Off", Gui).Interactable = false
Make("TextButton", "N-1", Gui)
Gui.Parent = Root
local Rule = Instance.new("StyleRule")
Rule:SetProperty("BackgroundTransparency", 0.25)
Rule.Parent = Sheet
Settle()
local function Matches()
	local Out = {}
	for _, I in All do
		local V = I:GetStyled("BackgroundTransparency")
		if V ~= 0 then
			table.insert(Out, I.Name)
		end
	end
	return table.concat(Out, ",")
end
local function Shown(Text)
	return (string.gsub(string.gsub(Text, "\t", "\\t"), "\n", "\\n"))
end
for _, Selector in {
	-- classes: case-sensitive, a class matches its subclasses
	"Frame", "frame", "FRAME", "GuiObject", "GuiButton", "GuiBase2d", "Instance", "ScreenGui", "BasePart", "Nope", "123", "*",
	-- tags and names: case-sensitive, letters, digits, '-' and '_'
	".T1", ".t1", ".T1.T2", ".T2.T1", "Frame.T2", ".Nope", ".a-b", ".a_b", ".2x", ".a", "Frame.T1.T1",
	"#A", "#a", "#N-1", "#N", "Frame#B", "#B.T1", "TextButton#Btn", "#A#B", "#A.T1.a-b",
	-- states: case-insensitive names; Idle, Hover, Press and NonInteractable only
	":Idle", ":IDLE", ":Hover", ":hover", ":Press", ":NonInteractable", ":nonInteractable", "ImageButton:NonInteractable",
	"TextButton:Press:Hover", ":Focus", ":Selected", "Frame:Nope", ".T1:Idle", ":Idle.T1", ":Idle#A",
	-- whitespace inside a part list is ignored; two classes or names in one element are an error that keeps the first
	"#A Frame", ".T1 .T2", "Frame TextLabel", "Frame Frame", " Frame ", "frame.T1",
	-- combinators: > a child, >> a descendant, a leading one relative to the link's parent
	"Frame > TextLabel", "Frame>TextLabel", "Frame >> TextLabel", "Frame>>TextLabel", "Frame\t>\tTextLabel", "Frame\n>TextLabel",
	"#A > Frame > TextButton", "#A >> TextButton", "#A > #L2", "#A >> #L2", "ScreenGui > Frame", "ScreenGui >> Frame", "Folder > Frame",
	"#S > Frame", ".T1 > .T2", "> Frame", ">> Frame", ">>Frame", "> #A > Frame", ">> Frame >> TextLabel", "> > Frame", "Frame > > TextLabel",
	"TextLabel < Frame", "Frame ~ TextLabel", "Frame + TextLabel", "Frame >", "Frame >>",
	-- lists
	"Frame, TextLabel", "Frame,TextLabel", "#L1, #L2", "TextLabel, TextLabel", "Frame > TextLabel, #N-1", "#A, frame", "Frame ,", ", Frame", "#A,",
	-- pseudo-instances match no GuiObject; property comparators are parsed and ignored
	"::UICorner", "Frame::UICorner", "Frame::Nope", "Frame::", "Frame::UICorner > TextLabel",
	"Frame[Visible=false]", "Frame[LayoutOrder=1]", "Frame[Visible = false]", "Frame[Visible]", "[Name=A]", "[Nope]", "Frame[", "Frame]",
	-- query references
	"@Nope", "Frame@x", "@",
	-- the rest
	"", " ", "#", ".", "Frame!!", "Frame#", "Frame.", "@Frame", "*Frame", "Frame:not(.T1)", "#Ä", "Frame\\.x",
} do
	local Before = Rule.SelectorError
	Rule.Selector = Selector
	local Now = Rule.SelectorError
	Settle()
	print(string.format("[%s] err=[%s]%s match=%s", Shown(Selector), Rule.SelectorError,
		if Now ~= Before then " (changed at the write)" else "", Matches()))
end
Gui:Destroy()
