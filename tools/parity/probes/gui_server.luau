-- The GUI a server lays out, beside a client's: a 100 x 50 frame at (10, 20) with a label at half its size inside, in a
-- ScreenGui in StarterGui, in a Folder of the Workspace, in ReplicatedStorage and held by nothing, read in the frame that made
-- it and a frame later; a list's and a grid's sizes. On a server only (a client's screen and text differ from r-engine's client by
-- design): the screen it lays out on, the text it does not measure, a BillboardGui, the Changed signals a read brings, and
-- which trees it lays out at a frame with no read (a frame added to each, counted by its AbsolutePosition's Changed).
local RunService = game:GetService("RunService")
local Server = RunService:IsServer()
P.sync()
local function V(Value)
	return P.f32s(Value.X, Value.Y)
end
local function R(Object)
	return V(Object.AbsoluteSize) .. " @ " .. V(Object.AbsolutePosition)
end

local function Build(Parent)
	local Gui = Instance.new("ScreenGui")
	local F = Instance.new("Frame")
	F.Size = UDim2.fromOffset(100, 50)
	F.Position = UDim2.fromOffset(10, 20)
	local L = Instance.new("TextLabel")
	L.Size = UDim2.fromScale(0.5, 0.5)
	L.Text = "Hello"
	L.TextSize = 14
	L.Parent = F
	local S = Instance.new("Frame")
	S.Size = UDim2.fromScale(0.5, 0.25)
	S.Position = UDim2.fromScale(0.5, 0.5)
	S.Parent = Gui
	F.Parent = Gui
	Gui.Parent = Parent
	return Gui, F, L, S
end
local function Report(Tag, Gui, F, L, S)
	print(Tag, "frame", R(F), "label", R(L))
	if Server then
		print(Tag, "screen", R(Gui), "scaled", R(S), "bounds", V(L.TextBounds), L.TextFits)
	end
end
local Folder = Instance.new("Folder")
Folder.Parent = workspace
for _, Place in { { "StarterGui", game:GetService("StarterGui") }, { "Folder in Workspace", Folder }, { "ReplicatedStorage", game:GetService("ReplicatedStorage") }, { "no parent", nil } } do
	local Gui, F, L, S = Build(Place[2])
	Report(Place[1] .. " at once", Gui, F, L, S)
	task.wait()
	Report(Place[1] .. " a frame later", Gui, F, L, S)
	local Gui2, F2, L2, S2 = Build(Place[2])
	task.wait()
	Report(Place[1] .. " first read a frame later", Gui2, F2, L2, S2)
end

do
	local Gui = Instance.new("ScreenGui")
	local List = Instance.new("Frame")
	List.Size = UDim2.fromOffset(200, 300)
	List.Position = UDim2.fromOffset(5, 6)
	local Layout = Instance.new("UIListLayout")
	Layout.Padding = UDim.new(0, 4)
	Layout.Parent = List
	local Last
	for Index = 1, 2 do
		Last = Instance.new("Frame")
		Last.Size = UDim2.new(1, 0, 0, 30 * Index)
		Last.Parent = List
	end
	local Grid = Instance.new("Frame")
	Grid.Size = UDim2.fromOffset(210, 100)
	Grid.Position = UDim2.fromOffset(300, 6)
	local GridLayout = Instance.new("UIGridLayout")
	GridLayout.CellSize = UDim2.fromOffset(50, 40)
	GridLayout.Parent = Grid
	for _ = 1, 5 do
		Instance.new("Frame").Parent = Grid
	end
	local Auto = Instance.new("Frame")
	Auto.AutomaticSize = Enum.AutomaticSize.XY
	Auto.Size = UDim2.fromOffset(0, 0)
	Auto.Position = UDim2.fromOffset(5, 400)
	local Inner = Instance.new("Frame")
	Inner.Size = UDim2.fromOffset(30, 40)
	Inner.Position = UDim2.fromOffset(10, 0)
	Inner.Parent = Auto
	Auto.Parent = Gui
	List.Parent = Gui
	Grid.Parent = Gui
	Gui.Parent = game:GetService("StarterGui")
	task.wait()
	print("list", V(Layout.AbsoluteContentSize), R(Last))
	print("grid", V(GridLayout.AbsoluteContentSize), V(GridLayout.AbsoluteCellSize), V(GridLayout.AbsoluteCellCount))
	print("automatic", R(Auto))
end

if not Server then
	return
end

-- text a server does not measure
do
	local Gui = Instance.new("ScreenGui")
	local Text = Instance.new("TextButton")
	Text.AutomaticSize = Enum.AutomaticSize.Y
	Text.Size = UDim2.fromOffset(80, 10)
	Text.Text = "A button with words"
	Text.TextWrapped = true
	Text.Parent = Gui
	local Auto = Instance.new("TextLabel")
	Auto.AutomaticSize = Enum.AutomaticSize.XY
	Auto.Size = UDim2.fromOffset(0, 0)
	Auto.Position = UDim2.fromOffset(5, 100)
	Auto.Text = "Some text here"
	Auto.TextSize = 18
	Auto.Parent = Gui
	Gui.Parent = game:GetService("StarterGui")
	task.wait()
	print("text", R(Text), V(Text.TextBounds), Text.TextFits, "automatic", R(Auto), V(Auto.TextBounds))
end

-- a BillboardGui and a SurfaceGui
do
	local Part = Instance.new("Part")
	Part.Anchored = true
	Part.Parent = workspace
	local Billboard = Instance.new("BillboardGui")
	Billboard.Size = UDim2.fromOffset(200, 50)
	Billboard.Adornee = Part
	local BF = Instance.new("Frame")
	BF.Size = UDim2.fromOffset(30, 30)
	BF.Position = UDim2.new(0.5, 3, 0, 4)
	BF.Parent = Billboard
	Billboard.Parent = Part
	local Surface = Instance.new("SurfaceGui")
	local SF = Instance.new("Frame")
	SF.Size = UDim2.fromScale(0.5, 0.5)
	SF.Position = UDim2.fromOffset(3, 4)
	SF.Parent = Surface
	Surface.Parent = Part
	task.wait()
	print("billboard", R(Billboard), "frame", R(BF))
	print("surface", R(Surface), "frame", R(SF))
end

-- Changed: none before a read, then at the frames that lay the tree out
do
	local Gui = Instance.new("ScreenGui")
	local F = Instance.new("Frame")
	F.Size = UDim2.fromOffset(100, 50)
	F.Position = UDim2.fromOffset(10, 20)
	local Counts = { size = 0, position = 0, gui = 0 }
	F:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() Counts.size += 1 end)
	F:GetPropertyChangedSignal("AbsolutePosition"):Connect(function() Counts.position += 1 end)
	Gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() Counts.gui += 1 end)
	F.Parent = Gui
	Gui.Parent = game:GetService("StarterGui")
	local function Line(Tag)
		print("signals", Tag, Counts.size, Counts.position, Counts.gui)
	end
	task.wait()
	task.wait()
	task.wait()
	Line("three frames, no read")
	print("signals read", R(F))
	Line("just after the read")
	task.wait()
	Line("a frame after the read")
	F.Size = UDim2.fromOffset(120, 60)
	F.Position = UDim2.fromOffset(30, 40)
	task.wait()
	task.wait()
	Line("two frames after a resize, no read")
	print("signals read", R(F))
	task.wait()
	Line("a frame after the second read")
	F.Size = UDim2.fromOffset(140, 70)
	print("signals read at once", R(F))
	Line("just after a resize and read")
	task.wait()
	Line("a frame after")
end

-- what a server lays out at a frame with no read
local function Added(Name, Holder)
	local Count = 0
	local F = Instance.new("Frame")
	F.Size = UDim2.fromOffset(50, 50)
	F.Position = UDim2.fromOffset(30, 40)
	F:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
		Count += 1
	end)
	F.Parent = Holder
	task.wait()
	task.wait()
	task.wait()
	print("added to", Name, "signals", Count)
end
do
	local Part = Instance.new("Part")
	Part.Anchored = true
	Part.Parent = workspace
	local Billboard = Instance.new("BillboardGui")
	Billboard.Size = UDim2.fromOffset(200, 100)
	Billboard.Parent = Part
	Added("a billboard", Billboard)
	local Surface = Instance.new("SurfaceGui")
	Surface.Parent = Part
	Added("a surface gui", Surface)
end
do
	local Starter = Instance.new("ScreenGui")
	Starter.Parent = game:GetService("StarterGui")
	Added("a gui never read", Starter)
	local Read = Instance.new("ScreenGui")
	Read.Parent = game:GetService("StarterGui")
	print("read", V(Read.AbsoluteSize))
	Added("a gui read once", Read)
	local Read2 = Instance.new("ScreenGui")
	Read2.Parent = game:GetService("ReplicatedStorage")
	local Deep = Instance.new("Frame")
	Deep.Parent = Read2
	print("read through a frame", V(Deep.AbsoluteSize))
	Added("a gui read once through a frame", Read2)
	local Moved = Instance.new("ScreenGui")
	Moved.Parent = game:GetService("StarterGui")
	print("read", V(Moved.AbsoluteSize))
	Moved.Parent = game:GetService("ReplicatedStorage")
	Added("a gui read once, then moved", Moved)
	local Holder = Instance.new("Folder")
	Holder.Parent = workspace
	local Root = Instance.new("Frame")
	Root.Size = UDim2.fromOffset(300, 300)
	Root.Parent = Holder
	print("read", V(Root.AbsoluteSize))
	Added("a frame read once in a folder", Root)
	local Back = Instance.new("ScreenGui")
	Back.Parent = game:GetService("StarterGui")
	print("read", V(Back.AbsoluteSize))
	Back.Parent = nil
	task.wait()
	Back.Parent = game:GetService("StarterGui")
	Added("a gui read once, out and back", Back)
end
