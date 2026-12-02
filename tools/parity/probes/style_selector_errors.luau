-- When a rule's SelectorError is set: with no StyleLink anywhere, with a sheetless link, with a link; for a rule in a sheet in
-- ReplicatedStorage or a PlayerGui, a nested rule, a rule in a parentless sheet and a rule with no parent; and whether Changed
-- "SelectorError" fires. Each line reads SelectorError some frames after the writes and counts the Changed "SelectorError" events.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LP = Players.LocalPlayer
local Root = if LP then LP:WaitForChild("PlayerGui") else workspace
local function Frames(N)
	for _ = 1, N do
		task.wait()
	end
end
local Links = 0
for _, I in game:GetDescendants() do
	if I:IsA("StyleLink") then
		Links += 1
	end
end
print("links at the start", Links)
local Rules = {}
local function Rule(Label, Parent)
	local R = Instance.new("StyleRule")
	R.Name = Label
	local Entry = { R, 0, Label }
	R.Changed:Connect(function(Name)
		if Name == "SelectorError" then
			Entry[2] += 1
		end
	end)
	R.Parent = Parent
	table.insert(Rules, Entry)
	return R
end
local RSSheet = Instance.new("StyleSheet")
RSSheet.Parent = ReplicatedStorage
local GuiSheet = Instance.new("StyleSheet")
local Gui = Instance.new("ScreenGui")
Gui.Name = "G"
GuiSheet.Parent = Gui
Gui.Parent = Root
local AwaySheet = Instance.new("StyleSheet")
Rule("ReplicatedStorage", RSSheet)
Rule("PlayerGui", GuiSheet)
Rule("away", AwaySheet)
Rule("alone", nil)
local Nest = Rule("nested parent", RSSheet)
Rule("nested child", Nest)
Frames(4)
local function Report(Label)
	for _, Entry in Rules do
		print(Label, Entry[3], "[" .. Entry[1].SelectorError .. "]")
		Entry[2] = 0
	end
end
local function Events(Label)
	for _, Entry in Rules do
		print(Label, Entry[3], "[" .. Entry[1].SelectorError .. "]", "| events", Entry[2])
		Entry[2] = 0
	end
end
local function Write(Selector, ChildSelector)
	for _, Entry in Rules do
		Entry[1].Selector = if Entry[3] == "nested child" then ChildSelector else Selector
	end
	local Now = {}
	for _, Entry in Rules do
		table.insert(Now, Entry[3] .. "=[" .. Entry[1].SelectorError .. "]")
	end
	print("at the write", table.concat(Now, " "))
end
Report("made")
Write("Frame TextLabel", "#A#B")
Frames(1)
Report("no link, a frame later")
Frames(3)
Events("no link, frames later")
Write("#A >", "#A >")
Frames(4)
Events("no link, a syntax error")
Write("Frame", "#C")
Frames(4)
Events("no link, fixed")
local Away = Instance.new("StyleLink")
Write("Nope#A", ".T:Nope")
Frames(4)
Events("a link out of the DataModel")
Away.Parent = Gui
Frames(4)
Events("a sheetless link in the DataModel")
Write("Frame Frame", "#A#B")
Frames(4)
Events("a sheetless link in the DataModel, written")
Away.StyleSheet = GuiSheet
Frames(4)
Events("a link with the PlayerGui sheet")
Write("Frame #A#B", "#Q#R")
Frames(1)
Report("a link, a frame later")
Frames(3)
Events("a link, frames later")
Away:Destroy()
Write("Frame", "Frame")
Frames(4)
Events("the link destroyed, fixed")
Write("#A#B", "::Frame")
Frames(4)
Events("the link destroyed, errors")
Gui:Destroy()
RSSheet:Destroy()
-- a rule's sheet out of the DataModel and back, the same error, a nested rule's errors, rules in no sheet
local Watched = {}
local function Watch(R)
	Watched[R] = 0
	R.Changed:Connect(function(Name)
		if Name == "SelectorError" then
			Watched[R] += 1
		end
	end)
end
local function Seen(R)
	local Count = Watched[R]
	Watched[R] = 0
	return "[" .. R.SelectorError .. "] events " .. Count
end
local Store = Instance.new("StyleSheet")
Store.Parent = ReplicatedStorage
local R = Instance.new("StyleRule")
R.Selector = "Frame Frame"
Watch(R)
Frames(3)
print("edges written out of the DataModel, no parent", Seen(R))
R.Parent = Store
Frames(3)
print("edges entered the DataModel", Seen(R))
R.Selector = "TextLabel Frame"
Frames(3)
print("edges another text, the same error", Seen(R))
R.Selector = "TextLabel Frame"
Frames(3)
print("edges the same text again", Seen(R))
Store.Parent = nil
Frames(2)
R.Selector = "#A#B"
Frames(3)
print("edges written while its sheet is out of the DataModel", Seen(R))
Store.Parent = ReplicatedStorage
Frames(3)
print("edges its sheet back in the DataModel", Seen(R))
local Child = Instance.new("StyleRule")
Child.Selector = "#C"
Watch(Child)
Child.Parent = R
Frames(3)
print("edges a nested rule added", "parent", Seen(R), "| child", Seen(Child))
R.Selector = "Frame"
Frames(3)
print("edges the parent fixed", "parent", Seen(R), "| child", Seen(Child))
R.Selector = "Frame >"
Frames(3)
print("edges the parent broken", "parent", Seen(R), "| child", Seen(Child))
Child.Selector = "#Q >"
Frames(3)
print("edges the child broken too", "parent", Seen(R), "| child", Seen(Child))
R.Selector = "Frame #A#B"
Child.Selector = "#Q#R"
Frames(3)
print("edges a merge against the child's own error", "parent", Seen(R), "| child", Seen(Child))
local Folder = Instance.new("Folder")
Folder.Parent = ReplicatedStorage
local Loose = Instance.new("StyleRule")
Loose.Selector = "Frame Frame"
Watch(Loose)
Loose.Parent = Folder
Frames(3)
print("edges a rule in a Folder, no sheet", Seen(Loose))
Loose.Parent = workspace
Frames(3)
print("edges a rule in the Workspace", Seen(Loose))
local InLink = Instance.new("StyleLink")
InLink.Parent = ReplicatedStorage
Loose.Parent = InLink
Loose.Selector = "#A#B"
Frames(3)
print("edges a rule in a StyleLink", Seen(Loose))
local Moving = Instance.new("Folder")
Loose.Parent = Moving
Moving.Parent = Store
Frames(3)
print("edges a Folder holding it moved into the sheet", Seen(Loose))
InLink:Destroy()
Folder:Destroy()
Store:Destroy()
