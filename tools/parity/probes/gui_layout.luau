-- parity: device=desktop rendered
-- The GUI layout a client computes, read by a script with nothing drawn for it: AbsolutePosition, AbsoluteSize and
-- AbsoluteRotation of frames sized and placed by Scale and Offset with AnchorPoints, inside UIPadding, held by
-- UISizeConstraint and UIAspectRatioConstraint, in UIListLayout and UIGridLayout (their AbsoluteContentSize, a grid's
-- AbsoluteCellSize and AbsoluteCellCount), ScrollingFrames (AbsoluteCanvasSize, AbsoluteWindowSize, a clamped
-- CanvasPosition), AutomaticSize frames, rotated and clipped descendants, a BillboardGui sized in pixels and a SurfaceGui.
-- No text: every value is the layout's own, printed to the float32 bit.
local Players = game:GetService("Players")
P.sync()
local function V(Value)
	return P.f32s(Value.X, Value.Y)
end
local function Rect(Name, Object)
	print(Name, V(Object.AbsolutePosition), V(Object.AbsoluteSize), P.f32(Object.AbsoluteRotation))
end
local function Frame(Parent, Name, Size, Position, Anchor)
	local Object = Instance.new("Frame")
	Object.Name = Name
	Object.Size = Size
	Object.Position = Position or UDim2.new()
	Object.AnchorPoint = Anchor or Vector2.zero
	Object.Parent = Parent
	return Object
end

local PlayerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local Gui = Instance.new("ScreenGui")
Gui.Name = "ParityGuiLayout"
Gui.ResetOnSpawn = false
Gui.Parent = PlayerGui
local Flat = Instance.new("ScreenGui")
Flat.Name = "ParityGuiLayoutInset"
Flat.ResetOnSpawn = false
Flat.IgnoreGuiInset = true
Flat.Parent = PlayerGui

-- 1. Scale and Offset, nested, with AnchorPoints (fractional scales: the products are float32)
local Holder = Frame(Gui, "Holder", UDim2.new(0.6173, -13, 0.4441, 27), UDim2.new(0.0371, 9, 0.0613, -4))
local Centre = Frame(Holder, "Centre", UDim2.new(0.333, 7, 0.271, 3), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
local Corner = Frame(Holder, "Corner", UDim2.new(0.1234, 11, 0.4321, -5), UDim2.fromScale(1, 1), Vector2.new(1, 1))
local Odd = Frame(Centre, "Odd", UDim2.new(0.7777, 0, 0.1111, 13), UDim2.new(0.13, 1, 0.77, -2), Vector2.new(0.25, 0.75))
local Under = Frame(Flat, "Under", UDim2.new(0.25, 3, 0.125, 5), UDim2.new(0.5, -7, 0, 0))
print("read at once", V(Odd.AbsolutePosition), V(Odd.AbsoluteSize))
task.wait()
Rect("gui", Gui)
Rect("flat", Flat)
for _, Object in { Holder, Centre, Corner, Odd, Under } do
	Rect(Object.Name, Object)
end

-- 2. UIPadding (scale and offset), UISizeConstraint, UIAspectRatioConstraint
local Padded = Frame(Gui, "Padded", UDim2.fromOffset(333, 211), UDim2.fromOffset(700, 40))
local Padding = Instance.new("UIPadding")
Padding.PaddingLeft = UDim.new(0.05, 3)
Padding.PaddingRight = UDim.new(0, 17)
Padding.PaddingTop = UDim.new(0.1, -2)
Padding.PaddingBottom = UDim.new(0.033, 5)
Padding.Parent = Padded
local Fill = Frame(Padded, "Fill", UDim2.fromScale(1, 1))
local Half = Frame(Padded, "Half", UDim2.new(0.5, 1, 0.5, 1), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
local Capped = Frame(Gui, "Capped", UDim2.new(0.9, 0, 0.05, 0), UDim2.fromOffset(20, 300))
local SizeLimit = Instance.new("UISizeConstraint")
SizeLimit.MaxSize = Vector2.new(401.5, 300)
SizeLimit.MinSize = Vector2.new(10, 77)
SizeLimit.Parent = Capped
local Wide = Frame(Gui, "Wide", UDim2.fromOffset(300, 300), UDim2.fromOffset(20, 400))
local Ratio = Instance.new("UIAspectRatioConstraint")
Ratio.AspectRatio = 1.7
Ratio.Parent = Wide
local Tall = Frame(Gui, "Tall", UDim2.new(0.2, 0, 0.3, 0), UDim2.fromOffset(340, 400))
local TallRatio = Instance.new("UIAspectRatioConstraint")
TallRatio.AspectRatio = 0.6
TallRatio.DominantAxis = Enum.DominantAxis.Height
TallRatio.AspectType = Enum.AspectType.ScaleWithParentSize
TallRatio.Parent = Tall
task.wait()
for _, Object in { Padded, Fill, Half, Capped, Wide, Tall } do
	Rect(Object.Name, Object)
end

-- 3. UIListLayout, vertical then horizontal, and UIGridLayout
local Column = Frame(Gui, "Column", UDim2.fromOffset(250, 400), UDim2.fromOffset(1000, 40))
local List = Instance.new("UIListLayout")
List.Padding = UDim.new(0.02, 3)
List.HorizontalAlignment = Enum.HorizontalAlignment.Center
List.SortOrder = Enum.SortOrder.LayoutOrder
List.Parent = Column
local Rows = {}
for Index = 1, 5 do
	local Row = Frame(Column, "Row" .. Index, UDim2.new(0.5 + Index * 0.07, 0, 0, 20 + Index * 3))
	Row.LayoutOrder = 6 - Index
	Rows[Index] = Row
end
task.wait()
print("list", V(List.AbsoluteContentSize))
for _, Row in Rows do
	Rect(Row.Name, Row)
end
List.FillDirection = Enum.FillDirection.Horizontal
List.VerticalAlignment = Enum.VerticalAlignment.Bottom
List.HorizontalAlignment = Enum.HorizontalAlignment.Right
print("horizontal", V(List.AbsoluteContentSize), V(Rows[1].AbsolutePosition), V(Rows[5].AbsolutePosition))
local Cells = Frame(Gui, "Cells", UDim2.fromOffset(317, 260), UDim2.fromOffset(1300, 40))
local Grid = Instance.new("UIGridLayout")
Grid.CellSize = UDim2.new(0.2, 7, 0, 33)
Grid.CellPadding = UDim2.new(0.01, 4, 0, 6)
Grid.StartCorner = Enum.StartCorner.TopRight
Grid.Parent = Cells
local Items = {}
for Index = 1, 11 do
	Items[Index] = Frame(Cells, "Cell" .. Index, UDim2.fromOffset(10, 10))
end
task.wait()
print("grid", V(Grid.AbsoluteContentSize), V(Grid.AbsoluteCellSize), V(Grid.AbsoluteCellCount))
for _, Index in { 1, 4, 5, 11 } do
	Rect(Items[Index].Name, Items[Index])
end
Grid.FillDirectionMaxCells = 2
Grid.FillDirection = Enum.FillDirection.Vertical
print("grid down", V(Grid.AbsoluteContentSize), V(Grid.AbsoluteCellCount), V(Items[3].AbsolutePosition), V(Items[11].AbsolutePosition))

-- 4. ScrollingFrames: a fixed canvas, a clamped CanvasPosition, an automatic canvas
local Scroller = Instance.new("ScrollingFrame")
Scroller.Name = "Scroller"
Scroller.Size = UDim2.fromOffset(240, 180)
Scroller.Position = UDim2.fromOffset(20, 520)
Scroller.CanvasSize = UDim2.new(1.5, 13, 2.25, 7)
Scroller.ScrollBarThickness = 9
Scroller.Parent = Gui
local Inside = Frame(Scroller, "Inside", UDim2.new(0.5, 0, 0.25, 0), UDim2.new(0.5, 5, 0.5, 5))
task.wait()
print("canvas", V(Scroller.AbsoluteCanvasSize), V(Scroller.AbsoluteWindowSize))
Rect("Inside", Inside)
Scroller.CanvasPosition = Vector2.new(10000, 77.5)
print("clamped", V(Scroller.CanvasPosition), V(Inside.AbsolutePosition))
Scroller.CanvasPosition = Vector2.new(-30, 120)
task.wait()
print("scrolled", V(Scroller.CanvasPosition), V(Inside.AbsolutePosition))
local Feed = Instance.new("ScrollingFrame")
Feed.Name = "Feed"
Feed.Size = UDim2.fromOffset(200, 150)
Feed.Position = UDim2.fromOffset(300, 520)
Feed.CanvasSize = UDim2.new()
Feed.AutomaticCanvasSize = Enum.AutomaticSize.Y
Feed.ScrollBarThickness = 6
Feed.Parent = Gui
local FeedList = Instance.new("UIListLayout")
FeedList.Padding = UDim.new(0, 4)
FeedList.Parent = Feed
for Index = 1, 7 do
	Frame(Feed, "Entry" .. Index, UDim2.new(1, -10, 0, 30 + Index))
end
task.wait()
print("automatic canvas", V(Feed.AbsoluteCanvasSize), V(Feed.AbsoluteWindowSize), V(FeedList.AbsoluteContentSize))

-- 5. AutomaticSize frames (XY around offset children and a padding; Y around a list)
local Grows = Frame(Gui, "Grows", UDim2.fromOffset(20, 10), UDim2.fromOffset(560, 520))
Grows.AutomaticSize = Enum.AutomaticSize.XY
local GrowPad = Instance.new("UIPadding")
GrowPad.PaddingLeft = UDim.new(0, 6)
GrowPad.PaddingTop = UDim.new(0, 4)
GrowPad.PaddingRight = UDim.new(0, 8)
GrowPad.Parent = Grows
Frame(Grows, "A", UDim2.fromOffset(77, 21), UDim2.fromOffset(5, 9))
Frame(Grows, "B", UDim2.fromOffset(31, 53), UDim2.fromOffset(40, 2))
local Stack = Frame(Gui, "Stack", UDim2.new(0, 150, 0, 0), UDim2.fromOffset(760, 520))
Stack.AutomaticSize = Enum.AutomaticSize.Y
local StackList = Instance.new("UIListLayout")
StackList.Padding = UDim.new(0, 5)
StackList.Parent = Stack
for Index = 1, 4 do
	Frame(Stack, "Item" .. Index, UDim2.new(1, 0, 0, 17 + Index))
end
task.wait()
Rect("Grows", Grows)
Rect("Stack", Stack)
print("stack content", V(StackList.AbsoluteContentSize))

-- 6. Rotated and clipped descendants
local Turned = Frame(Gui, "Turned", UDim2.fromOffset(160, 90), UDim2.fromOffset(960, 560))
Turned.Rotation = 33
local TurnedChild = Frame(Turned, "TurnedChild", UDim2.new(0.25, 4, 0.5, -3), UDim2.new(0.5, 0, 0.25, 2))
TurnedChild.Rotation = -12.5
local Clip = Frame(Gui, "Clip", UDim2.fromOffset(100, 60), UDim2.fromOffset(1200, 560))
Clip.ClipsDescendants = true
local Outside = Frame(Clip, "Outside", UDim2.fromOffset(80, 40), UDim2.fromOffset(70, 45))
task.wait()
for _, Object in { Turned, TurnedChild, Clip, Outside } do
	Rect(Object.Name, Object)
end

-- 7. A BillboardGui sized in pixels and a SurfaceGui, on a part in front of the camera (a billboard off the screen is not
-- laid out)
local Anchor = Instance.new("Part")
Anchor.Name = "ParityGuiAnchor"
Anchor.Anchored = true
Anchor.Size = Vector3.new(4, 4, 4)
Anchor.CFrame = workspace.CurrentCamera.CFrame * CFrame.new(0, 0, -30)
Anchor.Parent = workspace
local Board = Instance.new("BillboardGui")
Board.Name = "Board"
Board.Size = UDim2.fromOffset(217, 61)
Board.Adornee = Anchor
Board.AlwaysOnTop = true
Board.Parent = PlayerGui
local BoardChild = Frame(Board, "BoardChild", UDim2.new(0.5, -3, 0.75, 1), UDim2.fromScale(0.5, 1), Vector2.new(0.5, 1))
local Surface = Instance.new("SurfaceGui")
Surface.Name = "Surface"
Surface.Adornee = Anchor
Surface.CanvasSize = Vector2.new(413, 257)
Surface.Parent = PlayerGui
local SurfaceChild = Frame(Surface, "SurfaceChild", UDim2.new(0.3, 5, 0.6, -7), UDim2.new(0.1, 0, 0.2, 3))
for _ = 1, 5 do
	task.wait()
end
for _, Object in { Board, BoardChild, Surface, SurfaceChild } do
	Rect(Object.Name, Object)
end

-- 8. Held by nothing: a frame, its child, a label and a ScreenGui's content, never parented
local Loose = Frame(nil, "Loose", UDim2.fromOffset(120, 40), UDim2.fromOffset(10, 10))
local LooseChild = Frame(Loose, "LooseChild", UDim2.fromScale(0.5, 0.5))
local LooseLabel = Instance.new("TextLabel")
LooseLabel.Text = "Hello"
LooseLabel.Font = Enum.Font.SourceSans
LooseLabel.TextSize = 18
LooseLabel.Size = UDim2.fromOffset(100, 30)
local LooseGui = Instance.new("ScreenGui")
local LooseContent = Frame(LooseGui, "LooseContent", UDim2.new(0.5, 0, 0, 30))
for _, Object in { Loose, LooseChild, LooseLabel, LooseGui, LooseContent } do
	Rect("loose " .. Object.ClassName .. " " .. Object.Name, Object)
end
print("loose bounds", V(LooseLabel.TextBounds))

Gui:Destroy()
Flat:Destroy()
Board:Destroy()
Surface:Destroy()
Anchor:Destroy()
