-- parity: device=desktop rendered
-- The GUI layout of what text sizes, read by a script with nothing drawn for it: TextBounds of plain, wrapped, line-spaced
-- and capped labels in several fonts, under a UIScale, a TextButton's, an empty label's, and the AbsoluteSize text gives
-- AutomaticSize labels and the frame around them. r-engine measures text with Studio's measured per-font advances
-- (text_measure.rs): the cases here are those it lays out as a client does; the ones it measures a pixel or a line off
-- are in docs/engine.md ("GUI layout"), not here.
local Players = game:GetService("Players")
P.sync()
local function V(Value)
	return P.f32s(Value.X, Value.Y)
end
local PlayerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local Gui = Instance.new("ScreenGui")
Gui.Name = "ParityGuiText"
Gui.ResetOnSpawn = false
Gui.Parent = PlayerGui
local Labels = {}
local function Label(Name, Class, Text, Font, Size, Box, Extra)
	local Object = Instance.new(Class)
	Object.Name = Name
	Object.Text = Text
	Object.Font = Font
	Object.TextSize = Size
	Object.Size = Box
	Object.Position = UDim2.fromOffset(20 + (#Labels % 6) * 300, 20 + math.floor(#Labels / 6) * 140)
	for Key, Value in Extra or {} do
		Object[Key] = Value
	end
	Object.Parent = Gui
	table.insert(Labels, Object)
	return Object
end
local Sentence = "The quick brown fox jumps over the lazy dog"
for _, Font in { Enum.Font.SourceSans, Enum.Font.Arial, Enum.Font.FredokaOne } do
	Label("plain " .. Font.Name, "TextLabel", "Hello, world", Font, 18, UDim2.fromOffset(280, 40))
end
for _, Font in { Enum.Font.SourceSans, Enum.Font.Gotham, Enum.Font.GothamBold, Enum.Font.FredokaOne } do
	Label("wrapped " .. Font.Name, "TextLabel", Sentence, Font, 20, UDim2.fromOffset(150, 120), { TextWrapped = true })
end
local Capped = Label("scaled capped", "TextLabel", "Capped", Enum.Font.SourceSans, 14, UDim2.fromOffset(260, 120), { TextScaled = true })
local Cap = Instance.new("UITextSizeConstraint")
Cap.MaxTextSize = 30
Cap.Parent = Capped
Label("line height", "TextLabel", "One\nTwo\nThree", Enum.Font.SourceSans, 16, UDim2.fromOffset(200, 120), { LineHeight = 1.5 })
local Scaled = Label("uiscale", "TextLabel", "Under a scale", Enum.Font.Gotham, 16, UDim2.fromOffset(200, 40))
local Scale = Instance.new("UIScale")
Scale.Scale = 1.5
Scale.Parent = Scaled
Label("button", "TextButton", "Press", Enum.Font.GothamBold, 22, UDim2.fromOffset(160, 50))
Label("empty", "TextLabel", "", Enum.Font.SourceSans, 18, UDim2.fromOffset(100, 40))
local Wide = Label("auto x", "TextLabel", "Grows to fit this", Enum.Font.SourceSans, 18, UDim2.fromOffset(10, 30), { AutomaticSize = Enum.AutomaticSize.X })
local Both = Label("auto xy", "TextLabel", "Both\naxes", Enum.Font.Arial, 24, UDim2.fromOffset(0, 0), { AutomaticSize = Enum.AutomaticSize.XY })
local Card = Instance.new("Frame")
Card.Name = "Card"
Card.AutomaticSize = Enum.AutomaticSize.XY
Card.Size = UDim2.fromOffset(0, 0)
Card.Position = UDim2.fromOffset(20, 700)
Card.Parent = Gui
local CardList = Instance.new("UIListLayout")
CardList.Padding = UDim.new(0, 6)
CardList.Parent = Card
for Index, Text in { "Title text", "A longer line below it", "Last" } do
	local Line = Instance.new("TextLabel")
	Line.Name = "Line" .. Index
	Line.Text = Text
	Line.Font = Enum.Font.SourceSans
	Line.TextSize = 18 + Index * 2
	Line.AutomaticSize = Enum.AutomaticSize.XY
	Line.Size = UDim2.fromOffset(0, 0)
	Line.LayoutOrder = Index
	Line.Parent = Card
end
-- (a client lays text out in a stand-in face until the font's own has loaded: read once every face has)
game:GetService("ContentProvider"):PreloadAsync(Labels)
task.wait(2)
for _, Object in Labels do
	print(Object.Name, "bounds", V(Object.TextBounds), "fits", tostring(Object.TextFits))
end
for _, Object in { Wide, Both } do
	print(Object.Name, "size", V(Object.AbsoluteSize))
end
print("card", V(Card.AbsoluteSize), V(CardList.AbsoluteContentSize))
Gui:Destroy()
