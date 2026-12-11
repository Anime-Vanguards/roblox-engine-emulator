-- A GuiObject laid out in a GUI and then taken out of it (Parent = nil, Destroy, a Folder holding it taken out, a move to a
-- Folder of the Workspace): it keeps where its last placement in the GUI put it, in its parent's terms (from the parent's
-- content corner, in the parent's own units: after UIPadding and a list's placing, before the parent's scroll, UIScale and
-- rotation) and the AnchorPoint it was placed by (its own when its Position placed it, 0.5 in a grid's cell, 0 in a list's
-- row). A later Position or AnchorPoint moves nothing; a new Size grows from that point; its descendants are laid out from
-- it. One never laid out in a GUI sits at (0, 0).
local Server = game:GetService("RunService"):IsServer()
P.sync()
local function V(Value)
	return P.f32s(Value.X, Value.Y)
end
local function R(Object)
	return V(Object.AbsoluteSize) .. " @ " .. V(Object.AbsolutePosition)
end
local Gui = Instance.new("ScreenGui")
Gui.Parent = game:GetService("StarterGui")
local function Holder(Class)
	local Object = Instance.new(Class or "Frame")
	Object.Size = UDim2.fromOffset(300, 200)
	Object.Position = UDim2.fromOffset(100, 50)
	Object.Parent = Gui
	return Object
end
local function Label(Parent, Position, Size)
	local Object = Instance.new("TextLabel")
	Object.Position = Position or UDim2.fromOffset(1, 2)
	Object.Size = Size or UDim2.fromOffset(5, 1)
	Object.Parent = Parent
	return Object
end
local function Frame(Parent, Anchor, Position, Size)
	local Object = Instance.new("Frame")
	Object.AnchorPoint = Anchor or Vector2.zero
	Object.Position = Position or UDim2.fromOffset(20, 20)
	Object.Size = Size or UDim2.fromOffset(10, 10)
	Object.Parent = Parent
	return Object
end
-- A label in a Folder of a frame, with a child
local function Setup(Read)
	local H = Holder()
	local Folder = Instance.new("Folder")
	Folder.Parent = H
	local L = Label(Folder)
	local Child = Instance.new("Frame")
	Child.Position = UDim2.fromOffset(3, 4)
	Child.Size = UDim2.fromScale(2, 3)
	Child.Parent = L
	task.wait()
	if Read then
		print("laid out", R(L), "child", R(Child))
	end
	return L, Child, H, Folder
end
local function Detach(Name, Object)
	local Before = R(Object)
	Object.Parent = nil
	print(Name, "|", Before, "| detached", R(Object))
end

do
	local L, Child = Setup(true)
	L.Parent = nil
	print("detached at once", R(L), "child", R(Child))
	task.wait()
	print("detached a frame later", R(L), "child", R(Child))
	L.Position = UDim2.fromOffset(7, 8)
	print("detached, moved, at once", R(L), "child", R(Child))
	task.wait()
	print("detached, moved, a frame later", R(L), "child", R(Child))
	L.Size = UDim2.fromOffset(9, 9)
	task.wait()
	print("detached, resized", R(L), "child", R(Child))
	Child.Position = UDim2.fromOffset(5, 5)
	task.wait()
	print("detached, child moved", R(L), "child", R(Child))
end
if Server then
	-- laid out by a frame of the tree, never read: a server lays a ScreenGui a read laid out at every frame (a client lays its
	-- StarterGui out at every frame too, which r-engine's client does not yet: a server's line only)
	local L, Child = Setup(false)
	L.Parent = nil
	print("never read, detached", R(L), "child", R(Child))
end
do
	local L, Child, H = Setup(true)
	H.Parent = nil
	print("the frame detached", R(H), "label", R(L), "child", R(Child))
	task.wait()
	print("the frame detached a frame later", R(H), "label", R(L), "child", R(Child))
end
do
	local L, Child, _, Folder = Setup(true)
	Folder.Parent = nil
	print("the folder detached", R(L), "child", R(Child))
end
do
	local L, Child = Setup(true)
	local Elsewhere = Instance.new("Folder")
	Elsewhere.Parent = workspace
	L.Parent = Elsewhere
	print("moved to a folder in the workspace", R(L), "child", R(Child))
	task.wait()
	print("a frame later", R(L), "child", R(Child))
end
do
	local L, Child = Setup(true)
	L.Parent = nil
	task.wait()
	L.Parent = Gui
	print("put back in the gui", R(L), "child", R(Child))
end
do
	local Other = Instance.new("ScreenGui")
	Other.Parent = game:GetService("StarterGui")
	local H = Instance.new("Frame")
	H.Size = UDim2.fromOffset(300, 200)
	H.Position = UDim2.fromOffset(100, 50)
	H.Parent = Other
	local L = Label(H)
	task.wait()
	print("in a gui", R(H), "label", R(L))
	Other.Parent = nil
	print("the gui detached", R(H), "label", R(L))
end
do
	local L = Label(nil)
	print("never parented", R(L))
	task.wait()
	print("never parented a frame later", R(L))
end
do
	local Root = Instance.new("Frame")
	Root.Position = UDim2.fromOffset(1, 2)
	Root.Size = UDim2.fromOffset(5, 1)
	print("held by nothing", R(Root))
	Root.Parent = Gui
	print("then in the gui", R(Root))
	Root.Parent = nil
	print("out again", R(Root))
	Root.Position = UDim2.fromOffset(4, 4)
	print("out, moved", R(Root))
end
do
	local L = Setup(true)
	L:Destroy()
	print("destroyed", R(L))
end
do
	local Object = Frame(nil)
	local Holder = Instance.new("Folder")
	Holder.Parent = workspace
	Object.Parent = Holder
	task.wait()
	print("in a folder", R(Object))
	Object.Parent = Gui
	print("into the gui", R(Object))
	Object.Parent = Holder
	print("back to the folder", R(Object))
	Object.Position = UDim2.fromOffset(7, 8)
	Object.Size = UDim2.fromOffset(9, 9)
	task.wait()
	print("moved and resized in the folder", R(Object))
end

-- in the parent's terms
do
	local H = Holder()
	local Padding = Instance.new("UIPadding")
	Padding.PaddingLeft = UDim.new(0, 10)
	Padding.PaddingTop = UDim.new(0, 5)
	Padding.Parent = H
	local L = Label(H)
	task.wait()
	Detach("padded frame", L)
end
do
	local H = Holder()
	local List = Instance.new("UIListLayout")
	List.Padding = UDim.new(0, 3)
	List.SortOrder = Enum.SortOrder.LayoutOrder
	List.Parent = H
	local A = Instance.new("Frame")
	A.Size = UDim2.fromOffset(40, 20)
	A.LayoutOrder = 1
	A.Parent = H
	local L = Label(H)
	L.LayoutOrder = 2
	task.wait()
	Detach("list item", L)
end
do
	local H = Holder("ScrollingFrame")
	H.CanvasSize = UDim2.fromOffset(300, 1000)
	local L = Label(H, UDim2.fromOffset(1, 102))
	task.wait()
	H.CanvasPosition = Vector2.new(0, 40)
	task.wait()
	Detach("scrolled", L)
end
do
	local H = Holder()
	local L = Label(H, UDim2.new(0.5, 1, 0.25, 2))
	task.wait()
	Detach("scale position", L)
end
do
	local H = Holder()
	local L = Label(H)
	task.wait()
	H.Position = UDim2.fromOffset(150, 70)
	Detach("the frame moved", L)
end
do
	local H = Holder()
	local Scale = Instance.new("UIScale")
	Scale.Scale = 2
	Scale.Parent = H
	local L = Label(H, UDim2.fromOffset(4, 6))
	task.wait()
	Detach("scaled frame", L)
end
do
	local H = Holder()
	H.Rotation = 90
	local L = Label(H, UDim2.fromOffset(4, 6))
	task.wait()
	Detach("rotated frame", L)
end
do
	local H = Holder()
	local Inner = Instance.new("ScreenGui")
	Inner.Parent = H
	local L = Label(Inner, UDim2.fromOffset(4, 6))
	task.wait()
	Detach("in a screen gui in a frame", L)
end

-- the AnchorPoint it was placed by
do
	local F = Frame(Gui, Vector2.new(0.5, 0.5))
	task.wait()
	print("anchored", R(F))
	F.Parent = nil
	print("anchored, detached", R(F))
	F.AnchorPoint = Vector2.new(1, 1)
	print("anchored, detached, anchor 1", R(F))
	F.Size = UDim2.fromOffset(30, 30)
	print("anchored, detached, resized", R(F))
end
do
	local F = Frame(Gui, Vector2.new(1, 0), UDim2.fromOffset(50, 5))
	task.wait()
	print("anchored at 1 0", R(F))
	F.Parent = nil
	F.Size = UDim2.fromOffset(4, 4)
	print("anchored at 1 0, detached, resized", R(F))
end
do
	local H = Frame(Gui, nil, UDim2.fromOffset(100, 100), UDim2.fromOffset(200, 200))
	local Grid = Instance.new("UIGridLayout")
	Grid.CellSize = UDim2.fromOffset(60, 40)
	Grid.Parent = H
	local A = Frame(H)
	local B = Frame(H, Vector2.new(1, 1))
	task.wait()
	print("grid", R(A), "|", R(B))
	A.Parent = nil
	B.Parent = nil
	print("grid, detached", R(A), "|", R(B))
	A.Size = UDim2.fromOffset(4, 4)
	B.Size = UDim2.fromOffset(4, 4)
	print("grid, detached, resized", R(A), "|", R(B))
end
do
	local H = Frame(Gui, nil, UDim2.fromOffset(100, 100), UDim2.fromOffset(200, 200))
	local List = Instance.new("UIListLayout")
	List.HorizontalAlignment = Enum.HorizontalAlignment.Center
	List.Parent = H
	local A = Frame(H)
	local B = Frame(H, Vector2.new(0.5, 0.5))
	task.wait()
	print("list", R(A), "|", R(B))
	A.Parent = nil
	B.Parent = nil
	A.Size = UDim2.fromOffset(4, 4)
	B.Size = UDim2.fromOffset(4, 4)
	print("list, detached, resized", R(A), "|", R(B))
end
if Server then
	-- (never read before it left: laid out by the frame, as above)
	local F = Frame(Gui, nil, UDim2.fromOffset(30, 30))
	local Child = Frame(F, nil, UDim2.fromOffset(2, 2), UDim2.fromOffset(4, 4))
	task.wait()
	F.Parent = nil
	local Scale = Instance.new("UIScale")
	Scale.Scale = 2
	Scale.Parent = F
	print("detached, its own scale 2", R(F), "|", R(Child))
end
