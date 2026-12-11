-- Which font faces TextService:GetTextBoundsAsync measures as an Enum.Font face, and the widths of those that measure as
-- none, run in a playing client by tools/text-faces.mjs (which writes data/text-faces.json from what this prints, and
-- puts the family files to try in `Families` above this text). Each Enum.Font face is measured first through
-- GetTextBoundsAsync (which waits for the face to load) and then through GetTextSize, whose answer is what r-engine's tables
-- hold (an unloaded face would measure as SourceSans). Then every family file and cloud family (`rbxassetid://`, whose
-- name and faces GetFamilyInfoAsync lists), each FontWeight in both FontStyles: the bounds of two strings (a pangram, and
-- printable ASCII) at sizes 14, 20 and 48. A face whose bounds are no Enum.Font face's of its family that the tables hold
-- is measured in full: a line's height and the width of each printable ASCII character at 23 sizes. A face measuring in
-- full as one measured before (an Enum.Font face the tables hold too) is an alias of it, else a face of its own, with
-- sample strings to check the fit against.
--   enum <Enum.Font name> | <bounds> | <GetTextSize>
--   family <family> | ok                    a family file the client has
--   family <family> | error <message>       one it does not
--   faces <family> | <name> | <weight> <style>,...   a cloud family's name and the faces it has
--   face <family> <weight> <style> | <bounds>
--   glyphs <family> <weight> <style> | <height at each size> | <widths of character 32 at each size>;<of 33>;...
--   alias <family> <weight> <style> | <the face it measures as: an Enum.Font name, or <family> <weight> <style>>
--   sample <family> <weight> <style> | <text>\t<size>\t<width>\t<height>;...
local TextService = game:GetService("TextService")

local Texts = { "The quick brown fox jumps over the lazy dog" }
local Ascii = {}
for Code = 33, 126 do
	table.insert(Ascii, string.char(Code))
end
table.insert(Texts, table.concat(Ascii))
local Sizes = { 14, 20, 48 }
local GlyphSizes = { 8, 9, 10, 11, 12, 13, 14, 15, 16, 18, 20, 22, 24, 26, 28, 32, 36, 40, 48, 56, 64, 72, 100 }
local Samples = {
	"Hello", "WWW", "iii", "The quick brown fox jumps over the lazy dog", "1,234,567", "Level 12 - Wave 30/40", "  two  spaces ",
	"MMMMMMMMMMMMMMMMMMMM", "......", "AVAV", "To", "Te", "fi fl", "x2 +5%", "100%", "$1.5M", "Ready!", "Join Match",
}
local SampleSizes = { 8, 14, 20, 36 }

local Params = Instance.new("GetTextBoundsParams")
local function Measure(Text, Face, Size)
	Params.Text = Text
	Params.Font = Face
	Params.Size = Size
	return pcall(TextService.GetTextBoundsAsync, TextService, Params)
end

local function Bounds(Face)
	local Parts = {}
	for _, Text in Texts do
		for _, Size in Sizes do
			local Ok, Result = Measure(Text, Face, Size)
			table.insert(Parts, if Ok then `{Result.X}x{Result.Y}` else "error")
		end
	end
	return table.concat(Parts, " ")
end

-- a face in full: a line's height and each character's width at every size
local function Glyphs(Face)
	local Heights, Rows = {}, {}
	for _, Size in GlyphSizes do
		local _, Result = Measure("A", Face, Size)
		table.insert(Heights, Result.Y)
	end
	for Code = 32, 126 do
		local Row = table.create(#GlyphSizes)
		for Index, Size in GlyphSizes do
			if Code == 32 then
				-- (a space between two a's, less the two a's)
				local _, Spaced = Measure("a a", Face, Size)
				local _, Joined = Measure("aa", Face, Size)
				Row[Index] = Spaced.X - Joined.X
			else
				local _, Result = Measure(string.char(Code), Face, Size)
				Row[Index] = Result.X
			end
		end
		table.insert(Rows, table.concat(Row, ","))
	end
	return `{table.concat(Heights, ",")} | {table.concat(Rows, ";")}`
end

local function SampleText(Face)
	local Measured = {}
	for _, Text in Samples do
		for _, Size in SampleSizes do
			local _, Result = Measure(Text, Face, Size)
			table.insert(Measured, `{Text}\t{Size}\t{Result.X}\t{Result.Y}`)
		end
	end
	return table.concat(Measured, ";")
end

-- the Enum.Font faces the tables hold (GetTextSize's answer is the face's)
local Held = {}
for _, Item in Enum.Font:GetEnumItems() do
	local Ok, Face = pcall(Font.fromEnum, Item)
	if not Ok or Item.Name == "Unknown" then
		continue
	end
	local Measured = Bounds(Face)
	local Parts = {}
	for _, Text in Texts do
		for _, Size in Sizes do
			local Result = TextService:GetTextSize(Text, Size, Item, Vector2.new(1e6, 1e6))
			table.insert(Parts, `{Result.X}x{Result.Y}`)
		end
	end
	local Size = table.concat(Parts, " ")
	print(`enum {Item.Name} | {Measured} | {Size}`)
	if Measured == Size then
		table.insert(Held, { Item = Item, Face = Face, Bounds = Measured })
	end
end

-- the tables measured so far, by their text: the face they are
local Tables = {}
for _, Entry in Held do
	Tables[Glyphs(Entry.Face)] = Entry.Item.Name
end

for _, Family in Families do
	local Ok, Problem = Measure("Hi", Font.new(Family), 20)
	if not Ok then
		print(`family {Family} | error {Problem}`)
		continue
	end
	print(`family {Family} | ok`)
	if string.sub(Family, 1, 11) ~= "rbxasset://" then
		local Info = TextService:GetFamilyInfoAsync(Family)
		local Listed = {}
		for _, Face in Info.Faces do
			table.insert(Listed, `{Face.Weight.Name} {Face.Style.Name}`)
		end
		print(`faces {Family} | {Info.Name} | {table.concat(Listed, ",")}`)
	end
	local Own = {}
	for _, Entry in Held do
		if Entry.Face.Family == Family then
			Own[Entry.Bounds] = true
		end
	end
	for _, Style in { Enum.FontStyle.Normal, Enum.FontStyle.Italic } do
		for _, Weight in Enum.FontWeight:GetEnumItems() do
			local Face = Font.new(Family, Weight, Style)
			local Measured = Bounds(Face)
			local Name = `{Family} {Weight.Name} {Style.Name}`
			print(`face {Name} | {Measured}`)
			if Own[Measured] or string.find(Measured, "error", 1, true) then
				continue
			end
			local Table = Glyphs(Face)
			if Tables[Table] then
				print(`alias {Name} | {Tables[Table]}`)
			else
				Tables[Table] = Name
				print(`glyphs {Name} | {Table}`)
				print(`sample {Name} | {SampleText(Face)}`)
			end
		end
	end
end
