-- A GuiObject with no LayerCollector above it: in the DataModel (a Folder of the Workspace, the Workspace, a Model, a part,
-- ReplicatedStorage, a Folder there, StarterGui) as held by nothing, it sits at (0, 0) whatever its Position and AnchorPoint
-- while it has not been laid out in a GUI; its size is its own, its descendants are laid out from it, a ScreenGui inside it is
-- a collector of its own.
P.sync()
local function V(Value)
	return P.f32s(Value.X, Value.Y)
end
local function Frame(Parent, Size, Position, Anchor)
	local Object = Instance.new("Frame")
	Object.Size = Size or UDim2.fromOffset(5, 1)
	Object.Position = Position or UDim2.fromOffset(1, 2)
	if Anchor then
		Object.AnchorPoint = Anchor
	end
	Object.Parent = Parent
	return Object
end
local function Folder(Parent)
	local Object = Instance.new("Folder")
	Object.Parent = Parent
	return Object
end
local Rows = {}
local function Case(Name, Objects)
	table.insert(Rows, { Name, Objects })
end
local RS = game:GetService("ReplicatedStorage")

Case("a folder in the workspace", { Frame(Folder(workspace)) })
Case("the workspace", { Frame(workspace) })
Case("replicated storage", { Frame(RS) })
Case("a folder in replicated storage", { Frame(Folder(RS)) })
Case("starter gui", { Frame(game:GetService("StarterGui")) })
do
	local Model = Instance.new("Model")
	Model.Parent = workspace
	Case("a model in the workspace", { Frame(Model) })
end
do
	local Part = Instance.new("Part")
	Part.Anchored = true
	Part.Parent = workspace
	Case("a part in the workspace", { Frame(Part) })
end
do
	local Outer = Frame(Folder(workspace), UDim2.fromOffset(50, 40), UDim2.fromOffset(1, 2))
	local Inner = Frame(Outer, UDim2.new(0.5, 0, 1, -10), UDim2.fromOffset(3, 4))
	local Inner2 = Frame(Inner, UDim2.fromOffset(2, 2), UDim2.fromScale(1, 1))
	Case("nested in a folder", { Outer, Inner, Inner2 })
end
do
	local Outer = Frame(nil, UDim2.fromOffset(50, 40), UDim2.fromOffset(1, 2))
	local Inner = Frame(Outer, UDim2.new(0.5, 0, 1, -10), UDim2.fromOffset(3, 4))
	local Inner2 = Frame(Inner, UDim2.fromOffset(2, 2), UDim2.fromScale(1, 1))
	Case("nested, held by nothing", { Outer, Inner, Inner2 })
end
Case("scale size in a folder", { Frame(Folder(workspace), UDim2.new(0.5, 3, 0.5, 4)) })
Case("anchored in a folder", { Frame(Folder(workspace), UDim2.fromOffset(10, 10), UDim2.fromOffset(1, 2), Vector2.new(0.5, 0.5)) })
Case("anchored, held by nothing", { Frame(nil, UDim2.fromOffset(10, 10), UDim2.fromOffset(1, 2), Vector2.new(0.5, 0.5)) })
Case("scale position in a folder", { Frame(Folder(workspace), UDim2.fromOffset(5, 1), UDim2.new(0.5, 1, 0.5, 2)) })
do
	local Outer = Frame(Folder(workspace), UDim2.fromOffset(60, 100), UDim2.fromOffset(1, 2))
	local Layout = Instance.new("UIListLayout")
	Layout.Parent = Outer
	local A = Frame(Outer, UDim2.new(1, 0, 0, 20), UDim2.fromOffset(9, 9))
	local B = Frame(Outer, UDim2.new(1, 0, 0, 30), UDim2.fromOffset(9, 9))
	Case("a list in a folder", { Outer, A, B })
end
do
	local Scroll = Instance.new("ScrollingFrame")
	Scroll.Size = UDim2.fromOffset(100, 80)
	Scroll.Position = UDim2.fromOffset(1, 2)
	Scroll.CanvasSize = UDim2.fromOffset(100, 400)
	Scroll.Parent = Folder(workspace)
	local Child = Frame(Scroll, UDim2.fromOffset(10, 10), UDim2.fromOffset(3, 4))
	Case("a scrolling frame in a folder", { Scroll, Child })
end
do
	local Outer = Frame(Folder(workspace), UDim2.fromOffset(50, 40), UDim2.fromOffset(1, 2))
	local Inner = Instance.new("ScreenGui")
	Inner.Parent = Outer
	Case("a screen gui in a frame in a folder", { Outer, Frame(Inner) })
end

print("at once")
for _, Row in Rows do
	local Parts = {}
	for _, Object in Row[2] do
		table.insert(Parts, V(Object.AbsoluteSize) .. " @ " .. V(Object.AbsolutePosition))
	end
	print(Row[1], "|", table.concat(Parts, " | "))
end
task.wait()
print("a frame later")
for _, Row in Rows do
	local Parts = {}
	for _, Object in Row[2] do
		table.insert(Parts, V(Object.AbsoluteSize) .. " @ " .. V(Object.AbsolutePosition))
	end
	print(Row[1], "|", table.concat(Parts, " | "))
end
do
	local Object = Frame(Folder(workspace), UDim2.fromOffset(10, 10), UDim2.fromOffset(20, 20), Vector2.new(0.5, 0.5))
	task.wait()
	print("anchored in a folder, read", V(Object.AbsolutePosition))
	Object.Size = UDim2.fromOffset(20, 20)
	Object.Position = UDim2.fromOffset(7, 8)
	task.wait()
	print("resized and moved", V(Object.AbsoluteSize), V(Object.AbsolutePosition))
	Object.AnchorPoint = Vector2.new(1, 1)
	task.wait()
	print("anchored at 1", V(Object.AbsoluteSize), V(Object.AbsolutePosition))
end
