-- Pseudo-instances past style_pseudo and style_extras: a group of only `::Class`; names, comparators, tags, states and queries on a
-- pseudo segment, written there or merged in by a nested rule; which pseudo classes take a name and what a named one is; which
-- elements each class is made for; GetStyled with blank text and a name that takes no style; GetStyled's selector on instances
-- with no active styles (no link reaches them, or one entered a link's reach and no rule has matched it since).
local Players = game:GetService("Players")
local LP = Players.LocalPlayer
local Root = if LP then LP:WaitForChild("PlayerGui") else workspace
-- a sentinel of its own
local SGui = Instance.new("ScreenGui")
SGui.Name = "S"
local Sentinel = Instance.new("Frame")
Sentinel.Name = "Sentinel"
Sentinel.Parent = SGui
local SentinelSheet = Instance.new("StyleSheet")
SentinelSheet.Parent = SGui
local SentinelLink = Instance.new("StyleLink")
SentinelLink.StyleSheet = SentinelSheet
SentinelLink.Parent = SGui
local SentinelRule = Instance.new("StyleRule")
SentinelRule.Selector = "#Sentinel"
SentinelRule.Parent = SentinelSheet
SGui.Parent = Root
local Tick = 0
local function Settle()
	Tick += 1
	SentinelRule:SetProperty("LayoutOrder", Tick)
	local Count = 0
	repeat
		task.wait()
		Count += 1
	until Sentinel:GetStyled("LayoutOrder") == Tick or Count > 30
	task.wait()
end
local Gui = Instance.new("ScreenGui")
Gui.Name = "G"
local A = Instance.new("Frame")
A.Name = "A"
A.Parent = Gui
local K = Instance.new("Frame")
K.Name = "K"
K.Parent = A
local T = Instance.new("TextLabel")
T.Name = "T"
T.Parent = Gui
local Sheet = Instance.new("StyleSheet")
Sheet.Parent = Gui
local Link = Instance.new("StyleLink")
Link.StyleSheet = Sheet
Link.Parent = Gui
Gui.Parent = Root
Settle()
local function Read(I, Name, Selector)
	return P.try(function() return tostring(I:GetStyled(Name, Selector)) end)
end
local function Corners()
	return "Gui " .. Read(Gui, "CornerRadius", "::UICorner") .. " | A " .. Read(A, "CornerRadius", "::UICorner") .. " | K " .. Read(K, "CornerRadius", "::UICorner") .. " | T " .. Read(T, "CornerRadius", "::UICorner")
end
-- groups of only a pseudo-instance
for _, Selector in { "::UICorner", "  ::UICorner", "> ::UICorner", ">> ::UICorner", "::UICorner, #A::UIStroke", "#A, ::UICorner", "::UICorner::UIStroke", "::Frame" } do
	local R = Instance.new("StyleRule")
	R.Selector = Selector
	R:SetProperty("CornerRadius", UDim.new(0, 3))
	R.Parent = Sheet
	Settle()
	print("only a pseudo-instance [" .. Selector .. "] error [" .. R.SelectorError .. "]", Corners())
	R:Destroy()
	Settle()
end
-- what follows a pseudo class, written there
for _, Selector in { "#A::UICorner#B", "#A::UICorner #B", "#A::UICorner#UICorner", "#A::UIPadding#UIPadding", "#A::UICorner[Name=x]", "#A::UICorner .T", "#A::UICorner.T",
	"#A::UICorner:Hover", "#A::UICorner :Hover", "#A::UICorner@Q", "#A::UICorner > Frame", "::UICorner#B", "#A::Nope#B", "#A::Frame#B", "#A::UIStroke#B.T",
	"#A::UIStroke #B", "#A::UIStroke[Thickness=1]" } do
	local R = Instance.new("StyleRule")
	R.Selector = Selector
	R:SetProperties({ CornerRadius = UDim.new(0, 4), Thickness = 4 })
	R.Parent = Sheet
	Settle()
	print("pseudo text [" .. Selector .. "] error [" .. R.SelectorError .. "]", "| corner", Read(A, "CornerRadius", "::UICorner"), "| GetStyled", Read(A, "Name", Selector))
	R:Destroy()
	Settle()
end
-- what a nested rule merges into a pseudo segment
for _, Case in {
	{ "#A::UICorner", "#B" }, { "#A::UICorner", "#UICorner" }, { "#A::UICorner", "UICorner" }, { "#A::UICorner", "UIStroke" }, { "#A::UICorner", "Frame" },
	{ "#A::UICorner", "#A" }, { "#A::UICorner", ".T" }, { "#A::UICorner", ":Hover" }, { "#A::UICorner", "@Q" }, { "#A::UICorner", "> #B" },
	{ "#A::UICorner", ">> Frame" }, { "#A::UICorner", "::UIStroke" }, { "#A::UICorner", "[Name=x]" }, { "#A::UICorner", "#A#B" }, { "#A::UICorner", "#B, #C" },
	{ "#A::UICorner", "UICorner#B" }, { "#A", "[Name=x]" }, { "#A", "[CornerRadius=x]" }, { "#A", "::UICorner" },
} do
	local Outer = Instance.new("StyleRule")
	Outer.Selector = Case[1]
	Outer:SetProperties({ CornerRadius = UDim.new(0, 4), Rotation = 4 })
	Outer.Parent = Sheet
	local Inner = Instance.new("StyleRule")
	Inner.Selector = Case[2]
	Inner:SetProperties({ CornerRadius = UDim.new(0, 8), Thickness = 5, Rotation = 8 })
	Inner.Parent = Outer
	Settle()
	print("nested [" .. Case[1] .. "] { " .. Case[2] .. " } errors [" .. Outer.SelectorError .. "] [" .. Inner.SelectorError .. "]", "| corner", Read(A, "CornerRadius", "::UICorner"),
		"| stroke", Read(A, "Thickness", "::UIStroke"), "| rotation", P.num(A:GetStyled("Rotation")), "| K corner", Read(K, "CornerRadius", "::UICorner"))
	Outer:Destroy()
	Settle()
end
-- named pseudo-instances
local Classes = { "UICorner", "UIStroke", "UIPadding", "UIGradient", "UIAspectRatioConstraint", "UISizeConstraint", "UITextSizeConstraint", "UIListLayout",
	"UIGridLayout", "UIScale", "UIFlexItem", "UIPageLayout", "UITableLayout", "UIShadow" }
for _, Class in Classes do
	local Rule = Instance.new("StyleRule")
	Rule.Selector = "#T::" .. Class .. "#B"
	Rule.Parent = Sheet
	Settle()
	print("named", Class, "error [" .. Rule.SelectorError .. "]", "| ::" .. Class, Read(T, "Name", "::" .. Class), "| ::" .. Class .. "#B", Read(T, "Name", "::" .. Class .. "#B"))
	Rule:Destroy()
	Settle()
end
-- several named strokes: one each on a Frame, the last rule's on a TextLabel
for _, E in { A, T } do
	local Of = "#" .. E.Name
	local function Stroke(Label)
		Settle()
		print("strokes on", E.ClassName, Label, "| ::UIStroke", Read(E, "Thickness", "::UIStroke"), "| ::UIStroke#B", Read(E, "Thickness", "::UIStroke#B"), "| ::UIStroke#C", Read(E, "Thickness", "::UIStroke#C"))
	end
	local SB = Instance.new("StyleRule")
	SB.Selector = Of .. "::UIStroke#B"
	SB:SetProperty("Thickness", 5)
	SB.Parent = Sheet
	Stroke("#B 5")
	local SC = Instance.new("StyleRule")
	SC.Selector = Of .. "::UIStroke#C"
	SC:SetProperty("Thickness", 7)
	SC.Parent = Sheet
	Stroke("#B 5, #C 7")
	local SPlain = Instance.new("StyleRule")
	SPlain.Selector = Of .. "::UIStroke"
	SPlain:SetProperty("Thickness", 3)
	SPlain.Parent = Sheet
	Stroke("#B 5, #C 7, unnamed 3")
	SB:Destroy()
	SC:Destroy()
	Stroke("unnamed 3")
	local SNested = Instance.new("StyleRule")
	SNested.Selector = "#B"
	SNested:SetProperty("Thickness", 9)
	SNested.Parent = SPlain
	Stroke("unnamed 3 { #B 9 }")
	SPlain:Destroy()
	Settle()
end
-- which elements each pseudo class is made for
do
	local Made = Instance.new("ScreenGui")
	Made.Name = "PG"
	local MadeSheet = Instance.new("StyleSheet")
	MadeSheet.Parent = Made
	local MadeLink = Instance.new("StyleLink")
	MadeLink.StyleSheet = MadeSheet
	MadeLink.Parent = Made
	local Elements = {}
	for _, Class in { "Frame", "TextLabel", "TextButton", "TextBox", "ImageLabel", "ImageButton", "ScrollingFrame", "CanvasGroup", "ViewportFrame", "VideoFrame" } do
		local E = Instance.new(Class)
		E.Parent = Made
		table.insert(Elements, E)
	end
	local Collectors = {}
	for _, Class in { "SurfaceGui", "BillboardGui" } do
		local C = Instance.new(Class)
		local CLink = Instance.new("StyleLink")
		CLink.StyleSheet = MadeSheet
		CLink.Parent = C
		C.Parent = Root
		table.insert(Collectors, C)
	end
	Made.Parent = Root
	for _, Class in Classes do
		local Rule = Instance.new("StyleRule")
		Rule.Selector = "GuiBase2d::" .. Class
		Rule.Parent = MadeSheet
	end
	Settle()
	for _, E in { Made, table.unpack(Collectors), table.unpack(Elements) } do
		local Missing = {}
		for _, Class in Classes do
			local Ok, Error = pcall(function() return E:GetStyled("Parent", "::" .. Class) end)
			if not Ok and string.find(tostring(Error), "pseudo-instance does not exist", 1, true) then
				table.insert(Missing, Class)
			end
		end
		print("pseudo made for", E.ClassName, "| missing", table.concat(Missing, ","))
	end
	Made:Destroy()
	for _, C in Collectors do
		C:Destroy()
	end
end
-- GetStyled with blank text and a name that takes no style
local Away = Instance.new("Frame")
for _, Name in { "Name", "Parent", "ClassName", "Archivable", "AbsoluteSize", "GuiState", "Draggable", "SelectionBehaviorUp", "BackgroundTransparency", "Text", "Nope" } do
	print("blank", Name, "| A [ ]", Read(A, Name, " "), "| A no selector", Read(A, Name, nil), "| away [ ]", Read(Away, Name, " "), "| T [ ]", Read(T, Name, "  "))
end
local Again = Instance.new("StyleRule")
Again.Selector = "#A::UICorner"
Again.Parent = Sheet
Settle()
for _, Name in { "CornerRadius", "Name", "Parent", "Nope", "  " } do
	print("pseudo name", Name, "| A ::UICorner", Read(A, Name, "::UICorner"))
end
Again:Destroy()
Settle()
-- GetStyled's selector where no style reaches, or none is active
do
	local AwayCorner = Instance.new("UICorner")
	local Folder = Instance.new("Folder")
	Folder.Parent = Gui
	local Corner = Instance.new("UICorner")
	Corner.Parent = A
	local Unlinked = Instance.new("ScreenGui")
	Unlinked.Name = "U"
	local UF = Instance.new("Frame")
	UF.Parent = Unlinked
	Unlinked.Parent = Root
	local Sheetless = Instance.new("ScreenGui")
	Sheetless.Name = "Sheetless"
	local SheetlessLink = Instance.new("StyleLink")
	SheetlessLink.Parent = Sheetless
	local SF = Instance.new("Frame")
	SF.Parent = Sheetless
	Sheetless.Parent = Root
	local Distant = Instance.new("ScreenGui")
	Distant.Name = "Distant"
	local DistantSheet = Instance.new("StyleSheet")
	local DistantLink = Instance.new("StyleLink")
	DistantLink.StyleSheet = DistantSheet
	DistantLink.Parent = Distant
	local DF = Instance.new("Frame")
	DF.Parent = Distant
	Distant.Parent = Root
	local Stored = Instance.new("Frame")
	Stored.Parent = game:GetService("ReplicatedStorage")
	local Late = Instance.new("Frame")
	Late.Name = "Late"
	Late.Visible = false
	Late.Parent = Gui
	Settle()
	for _, Case in {
		{ "away Frame", Away, "BackgroundTransparency" }, { "away UICorner", AwayCorner, "CornerRadius" }, { "Folder in reach", Folder, "Name" },
		{ "UICorner in reach", Corner, "CornerRadius" }, { "Frame under no link", UF, "BackgroundTransparency" },
		{ "Frame under a sheetless link", SF, "BackgroundTransparency" }, { "Frame under a link to a sheet out of the DataModel", DF, "BackgroundTransparency" },
		{ "Frame in ReplicatedStorage", Stored, "BackgroundTransparency" }, { "Frame that entered reach since", Late, "BackgroundTransparency" },
		{ "K, in reach from the start", K, "BackgroundTransparency" }, { "the ScreenGui", Gui, "AutoLocalize" }, { "the sheet", Sheet, "Name" },
	} do
		for _, Selector in { "", " ", "::UICorner", "::Frame", "::Nope", "#A", "::UICorner, ::UIStroke" } do
			print("reach", Case[1], "[" .. Selector .. "]", Read(Case[2], Case[3], Selector))
		end
	end
	Unlinked:Destroy()
	Sheetless:Destroy()
	Distant:Destroy()
	Stored:Destroy()
	Folder:Destroy()
	Corner:Destroy()
	Late:Destroy()
end
-- when an instance has active styles
do
	local function Active(I)
		local Ok, Error = pcall(function() return I:GetStyled("AutoLocalize", " ") end)
		if Ok then
			return "active"
		end
		return if string.find(tostring(Error), "no active styles", 1, true) then "none" else "error " .. P.err(Error)
	end
	local AGui = Instance.new("ScreenGui")
	AGui.Name = "AG"
	local ASheet = Instance.new("StyleSheet")
	ASheet.Parent = AGui
	local ALink = Instance.new("StyleLink")
	ALink.StyleSheet = ASheet
	ALink.Parent = AGui
	local F1 = Instance.new("Frame")
	F1.Name = "F1"
	F1.Parent = AGui
	local Kid = Instance.new("Frame")
	Kid.Name = "Kid"
	Kid.Parent = F1
	AGui.Parent = Root
	Settle()
	local function Show(Label, ...)
		local Parts = {}
		for _, I in { ... } do
			table.insert(Parts, I.Name .. " " .. Active(I))
		end
		print("active", Label, "|", table.concat(Parts, " | "))
	end
	Show("an empty sheet", AGui, F1, Kid)
	local Nothing = Instance.new("StyleRule")
	Nothing.Selector = "#Nothing"
	Nothing.Parent = ASheet
	Settle()
	local F2 = Instance.new("Frame")
	F2.Name = "F2"
	F2.Parent = AGui
	Settle()
	Show("a Frame added under a rule that matches nothing", F2)
	Nothing:Destroy()
	Settle()
	Show("the rule gone", AGui, F1, Kid, F2)
	local F3 = Instance.new("Frame")
	F3.Name = "F3"
	F3.Parent = AGui
	Settle()
	Show("a Frame added to the empty sheet's reach", F3)
	local Match = Instance.new("StyleRule")
	Match.Selector = "#F3, #M, .Tag"
	Match:SetProperty("Rotation", 3)
	Match.Parent = ASheet
	Settle()
	Show("a rule matching F3", F3)
	local M = Instance.new("Frame")
	M.Name = "M"
	M.Parent = AGui
	local U = Instance.new("Frame")
	U.Name = "U"
	U.Parent = AGui
	local W = Instance.new("Frame")
	W.Name = "W"
	W.Parent = AGui
	local Holder = Instance.new("Frame")
	Holder.Name = "Holder"
	local Inside = Instance.new("Frame")
	Inside.Name = "Inside"
	Inside.Parent = Holder
	Holder.Parent = AGui
	Settle()
	Show("entered", M, U, W, Holder, Inside)
	U:AddTag("Tag")
	W.Name = "M"
	Settle()
	Show("U tagged, W renamed M", U, W)
	U:RemoveTag("Tag")
	W.Name = "W"
	Settle()
	Show("unmatched again", U, W)
	Match:Destroy()
	Settle()
	Show("that rule gone", Holder, Inside)
	Holder.Parent = nil
	Holder.Parent = AGui
	Settle()
	Show("Holder out and back in a frame", Holder)
	ALink.StyleSheet = nil
	Settle()
	Show("the link's sheet removed", AGui, F1, F3)
	ALink.StyleSheet = ASheet
	Settle()
	Show("the link's sheet set back", AGui, F1, F3)
	AGui:Destroy()
end
Gui:Destroy()
SGui:Destroy()
