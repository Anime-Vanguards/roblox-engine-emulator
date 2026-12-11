-- parity: identity=4
-- An Instance's Name keeps at most its first 100 bytes: a longer name is cut when it is set (no error), and the cut
-- value is what Name, GetFullName, FindFirstChild, a clone, a saved place and a script's chunk name see. The cut counts
-- bytes and does not move to a character boundary. (A chunk name holding a character cut in two is left out: Studio
-- keeps its bytes, r-engine's chunk names are text and read U+FFFD there; docs/engine.md.)
local function Shape(Text)
	local Chars = utf8.len(Text)
	local Tail = {}
	for Index = math.max(1, #Text - 3), #Text do
		table.insert(Tail, string.format("%02x", string.byte(Text, Index)))
	end
	return "bytes=" .. #Text .. " chars=" .. tostring(Chars) .. " tail=" .. table.concat(Tail, "")
end
local function Line(Label, ...)
	local Parts = { Label }
	for Index = 1, select("#", ...) do
		table.insert(Parts, tostring((select(Index, ...))))
	end
	print(table.concat(Parts, " | "))
end
local function Named(Text)
	local Part = Instance.new("Part")
	Part.Name = Text
	return Part
end
P.sync()

-- 1. the cut: ASCII, then 2-, 3- and 4-byte characters
local A = "a"
local E2 = utf8.char(0xE9)
local E3 = utf8.char(0x20AC)
local E4 = utf8.char(0x1F600)
for _, Count in { 99, 100, 101, 150 } do
	Line("ascii-" .. Count, Shape(Named(string.rep(A, Count)).Name))
end
for _, Count in { 50, 51, 100, 101, 150 } do
	Line("char2-" .. Count, Shape(Named(string.rep(E2, Count)).Name))
end
for _, Count in { 33, 34, 100, 101, 150 } do
	Line("char3-" .. Count, Shape(Named(string.rep(E3, Count)).Name))
end
for _, Count in { 25, 26, 100, 101, 150 } do
	Line("char4-" .. Count, Shape(Named(string.rep(E4, Count)).Name))
end
-- a character that straddles byte 100
Line("mid2", Shape(Named(string.rep(A, 99) .. string.rep(E2, 3)).Name))
Line("mid3", Shape(Named(string.rep(A, 98) .. string.rep(E3, 3)).Name))
Line("mid3b", Shape(Named(string.rep(A, 99) .. string.rep(E3, 3)).Name))
Line("mid4", Shape(Named(string.rep(A, 97) .. string.rep(E4, 3)).Name))
Line("mid4b", Shape(Named(string.rep(A, 98) .. string.rep(E4, 3)).Name))
Line("mid4c", Shape(Named(string.rep(A, 99) .. string.rep(E4, 3)).Name))
-- not UTF-8
Line("bytes-ff-150", Shape(Named(string.rep("\255", 150)).Name))
Line("bytes-lead-150", Shape(Named(string.rep(A, 98) .. string.rep("\227", 52)).Name))
Line("bytes-stray-cont", Shape(Named(string.rep(A, 99) .. string.rep("\128", 51)).Name))
-- slashes and dots
Line("slash-140", Shape(Named(string.rep("a/", 70)).Name))
Line("dots-140", Shape(Named(string.rep("a.", 70)).Name))

-- 2. where a name is set
local Long = string.rep("n", 150)
local Cut = string.rep("n", 100)
local Fresh = Instance.new("Folder")
Fresh.Name = Long
Line("assign-unparented", Fresh.Name == Cut, #Fresh.Name)
local Holder = Instance.new("Folder")
Holder.Name = "NameLengthHolder"
Holder.Parent = game:GetService("ReplicatedStorage")
local Child = Instance.new("Part")
Child.Parent = Holder
Child.Name = Long
Line("assign-parented", Child.Name == Cut, #Child.Name)
Line("find-by-cut", Holder:FindFirstChild(Cut) == Child, Holder:FindFirstChild(Long) == Child)
Line("index-by-cut", P.try(function() return Holder[Cut] == Child end), P.try(function() return Holder[Long] == Child end))
Line("clone", Shape(Child:Clone().Name))
Line("clone-of-folder", Shape(Fresh:Clone().Name))
local Made = Instance.new("Part", Holder)
Line("new-with-parent", Shape(Made.Name))
Made.Name = Long
Line("new-with-parent-set", Shape(Made.Name))
-- the same value written again, and a different long one with the same first 100 characters
local Changes = 0
Child:GetPropertyChangedSignal("Name"):Connect(function()
	Changes += 1
end)
Child.Name = Long
Child.Name = Long .. "x"
Child.Name = Cut
P.sync()
Line("changed-same-cut", Changes)
Child.Name = string.rep("m", 150)
P.sync()
Line("changed-new-cut", Changes, Shape(Child.Name))
Child.Name = Cut
local Renamed = 0
Holder.ChildAdded:Connect(function() end)
Child.Changed:Connect(function(Property)
	if Property == "Name" then
		Renamed += 1
	end
end)
Child.Name = string.rep("n", 120)
P.sync()
Line("changed-event", Renamed)

-- 3. attributes
local function Attribute(Label, Name)
	local Ok, Message = pcall(function()
		Child:SetAttribute(Name, 1)
	end)
	local Text = tostring(Message)
	Line(Label, Ok, #Text, string.sub(Text, 1, 70))
end
Attribute("attr-99", string.rep("b", 99))
Attribute("attr-100", string.rep("b", 100))
Attribute("attr-101", string.rep("b", 101))
Attribute("attr-char2-100", string.rep(E2, 100))
Attribute("attr-char2-101", string.rep(E2, 101))
Attribute("attr-char3-100", string.rep(E3, 100))
Attribute("attr-char4-100", string.rep(E4, 100))
Attribute("attr-char4-101", string.rep(E4, 101))
local Longest = {}
for Name in pairs(Child:GetAttributes()) do
	table.insert(Longest, #Name)
end
table.sort(Longest)
Line("attr-lengths", table.concat(Longest, ","))

-- 4. GetFullName with long names in the ancestry
local Outer = Instance.new("Model")
Outer.Name = string.rep("o", 150)
local Middle = Instance.new("Folder")
Middle.Name = string.rep("m", 120)
Middle.Parent = Outer
local Inner = Instance.new("ModuleScript")
Inner.Name = string.rep("i", 150)
Inner.Parent = Middle
Line("fullname-loose", #Outer:GetFullName(), #Middle:GetFullName(), #Inner:GetFullName())
Line("fullname-loose-text", Inner:GetFullName() == string.rep("o", 100) .. "." .. string.rep("m", 100) .. "." .. string.rep("i", 100))
local Alone = Instance.new("ModuleScript")
Alone.Name = Long
Line("fullname-alone", #Alone:GetFullName())
Outer.Parent = game:GetService("ReplicatedStorage")
Line("fullname-parented", #Inner:GetFullName(), string.sub(Inner:GetFullName(), 1, 20))
local Multi = Instance.new("Folder")
Multi.Name = string.rep(E3, 60)
Multi.Parent = Holder
Line("fullname-char3", #Multi:GetFullName(), utf8.len(Multi:GetFullName()))
Outer.Parent = nil

-- 5. a script's chunk name
local Scripts = Instance.new("Folder")
Scripts.Name = "NameLengthScripts"
Scripts.Parent = game:GetService("ReplicatedStorage")
local Counter = 0
local function Module(Name, Parent)
	Counter += 1
	local Made = Instance.new("ModuleScript")
	Made.Name = Name
	Made.Source = table.concat({
		"local M = {}",
		"function M.info() return debug.info(1, 's') end",
		"function M.fail() error('inside') end",
		"function M.trace() return debug.traceback('t') end",
		"-- " .. Counter,
		"return M",
	}, "\n")
	Made.Parent = Parent
	return Made
end
local function Chunk(Label, Made)
	local Ok, Loaded = pcall(require, Made)
	if not Ok then
		Line(Label, "require-error", tostring(Loaded))
		return
	end
	local Info = Loaded.info()
	local Failure = tostring(select(2, pcall(Loaded.fail)))
	Line(Label .. "-info", #Info, string.sub(Info, 1, 16), string.sub(Info, -12))
	Line(Label .. "-error", #Failure, string.sub(Failure, -24))
	Line(Label .. "-equal", Info == Made:GetFullName(), Info == string.sub(Made:GetFullName(), 1, #Info))
end
Chunk("chunk-short", Module("Short", Scripts))
Chunk("chunk-long", Module(string.rep("c", 150), Scripts))
Chunk("chunk-loose", Module(string.rep("l", 150), nil))
local Deep = Instance.new("Folder")
Deep.Name = string.rep("d", 150)
Deep.Parent = Scripts
local Deeper = Instance.new("Folder")
Deeper.Name = string.rep("e", 150)
Deeper.Parent = Deep
Chunk("chunk-deep", Module(string.rep("f", 150), Deeper))
Holder:Destroy()
Scripts:Destroy()
