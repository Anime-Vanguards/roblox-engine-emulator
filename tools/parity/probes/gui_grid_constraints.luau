-- A UIGridLayout's cell holding a UIAspectRatioConstraint or a UISizeConstraint: the item takes the constrained size and sits
-- centred in its cell, whatever its own Size, Position and AnchorPoint; a list's item for comparison. Each row reads the items'
-- AbsoluteSize and AbsolutePosition from the grid's frame. An item a constraint makes larger than its cell (a MinSize, a
-- ScaleWithParentSize ratio) takes a block of cells in Roblox and the grid packs around it; r-engine does not lay that out yet,
-- so it is left out here.
P.sync()
local function V(Value)
	return P.f32s(Value.X, Value.Y)
end
local Gui = Instance.new("ScreenGui")
Gui.Parent = game:GetService("StarterGui")
local Column = 0
local function Grid(Configure)
	local Holder = Instance.new("Frame")
	Holder.Size = UDim2.fromOffset(200, 400)
	Holder.Position = UDim2.fromOffset(Column * 210, 0)
	Column += 1
	local Layout = Instance.new("UIGridLayout")
	Layout.CellSize = UDim2.fromOffset(100, 80)
	Layout.CellPadding = UDim2.fromOffset(0, 0)
	if Configure then
		Configure(Layout)
	end
	Layout.Parent = Holder
	Holder.Parent = Gui
	return Holder, Layout
end
local function Cell(Holder, Class, Constraint, Size)
	local Object = Instance.new(Class or "Frame")
	Object.Size = Size or UDim2.fromScale(1, 1)
	if Constraint then
		Constraint.Parent = Object
	end
	Object.Parent = Holder
	return Object
end
local function Aspect(Ratio, Type, Axis)
	local Constraint = Instance.new("UIAspectRatioConstraint")
	Constraint.AspectRatio = Ratio
	if Type then
		Constraint.AspectType = Type
	end
	if Axis then
		Constraint.DominantAxis = Axis
	end
	return Constraint
end
local function Limit(Min, Max)
	local Constraint = Instance.new("UISizeConstraint")
	if Min then
		Constraint.MinSize = Min
	end
	if Max then
		Constraint.MaxSize = Max
	end
	return Constraint
end
local Rows = {}
local function Case(Name, Holder, Objects)
	table.insert(Rows, { Name, Holder, Objects })
end

do local H = Grid() Case("ImageButton ratio 1", H, { Cell(H, "ImageButton", Aspect(1)) }) end
do local H = Grid() Case("ratio 2", H, { Cell(H, "Frame", Aspect(2)) }) end
do local H = Grid() Case("TextButton ratio 0.5", H, { Cell(H, "TextButton", Aspect(0.5)) }) end
do local H = Grid() Case("ratio 1.3", H, { Cell(H, "Frame", Aspect(1.3)) }) end
do local H = Grid() Case("ratio 1, height axis", H, { Cell(H, "Frame", Aspect(1, nil, Enum.DominantAxis.Height)) }) end
do local H = Grid() Case("ratio 1, offset size", H, { Cell(H, "Frame", Aspect(1), UDim2.fromOffset(30, 30)) }) end
do local H = Grid() Case("no constraint, offset size", H, { Cell(H, "Frame", nil, UDim2.fromOffset(30, 30)) }) end
do local H = Grid() Case("max 50", H, { Cell(H, "Frame", Limit(nil, Vector2.new(50, 50))) }) end
do local H = Grid() Case("max 60 wide", H, { Cell(H, "Frame", Limit(nil, Vector2.new(60, 1000))) }) end
do
	local H = Grid()
	local Object = Cell(H, "Frame", Aspect(1))
	Limit(nil, Vector2.new(60, 1000)).Parent = Object
	Case("ratio 1 and max 60 wide", H, { Object })
end
do local H = Grid() Case("three cells, the middle ratio 1", H, { Cell(H), Cell(H, "Frame", Aspect(1)), Cell(H) }) end
do
	local H = Grid(function(Layout)
		Layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		Layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
		Layout.CellPadding = UDim2.fromOffset(4, 6)
	end)
	Case("centre bottom, padded", H, { Cell(H, "Frame", Aspect(1)), Cell(H, "Frame", Aspect(2)) })
end
do
	local H = Grid()
	local Object = Cell(H, "Frame", Aspect(1))
	Object.AnchorPoint = Vector2.new(0.5, 0.5)
	Object.Position = UDim2.fromOffset(7, 9)
	Case("ratio 1, anchored and placed", H, { Object })
end
do
	local H = Grid(function(Layout)
		Layout.CellSize = UDim2.new(0.5, 0, 0.2, 0)
	end)
	Case("scale cell, ratio 1", H, { Cell(H, "Frame", Aspect(1)) })
end
do
	local H = Grid()
	local Object = Cell(H, "Frame", Aspect(1))
	local Inner = Instance.new("Frame")
	Inner.Size = UDim2.fromScale(1, 1)
	Inner.Parent = Object
	local Inner2 = Instance.new("Frame")
	Inner2.Size = UDim2.fromScale(0.5, 0.5)
	Inner2.Position = UDim2.fromScale(0.5, 0.5)
	Inner2.Parent = Object
	Case("ratio 1 with children", H, { Object, Inner, Inner2 })
end
do
	local H = Grid(function(Layout)
		Layout.FillDirection = Enum.FillDirection.Vertical
		Layout.StartCorner = Enum.StartCorner.BottomRight
	end)
	Case("vertical from the bottom right", H, { Cell(H, "Frame", Aspect(1)), Cell(H, "Frame", Aspect(0.5)) })
end
do
	local Holder = Instance.new("Frame")
	Holder.Size = UDim2.fromOffset(200, 400)
	Holder.Position = UDim2.fromOffset(Column * 210, 0)
	Column += 1
	local Layout = Instance.new("UIListLayout")
	Layout.Parent = Holder
	Holder.Parent = Gui
	Case("a list's item, ratio 1", Holder, { Cell(Holder, "Frame", Aspect(1), UDim2.new(1, 0, 0, 80)), Cell(Holder, "Frame", nil, UDim2.new(1, 0, 0, 10)) })
end

task.wait()
for _, Row in Rows do
	local Base = Row[2].AbsolutePosition
	local Parts = {}
	for _, Object in Row[3] do
		table.insert(Parts, V(Object.AbsoluteSize) .. " @ " .. V(Object.AbsolutePosition - Base))
	end
	print(Row[1], "|", table.concat(Parts, " | "))
end
do
	local H, Layout = Grid()
	local Object = Cell(H, "Frame", Aspect(1))
	task.wait()
	print("before the cell changes", V(Object.AbsoluteSize), V(Object.AbsolutePosition - H.AbsolutePosition))
	Layout.CellSize = UDim2.fromOffset(60, 120)
	task.wait()
	print("after", V(Object.AbsoluteSize), V(Object.AbsolutePosition - H.AbsolutePosition), V(Layout.AbsoluteContentSize), V(Layout.AbsoluteCellSize))
	Object:FindFirstChildOfClass("UIAspectRatioConstraint").AspectRatio = 0.25
	task.wait()
	print("ratio 0.25", V(Object.AbsoluteSize), V(Object.AbsolutePosition - H.AbsolutePosition))
end
