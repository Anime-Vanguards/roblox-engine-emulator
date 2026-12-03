-- TextService:GetTextBoundsAsync(GetTextBoundsParams): the size of a text in a Font face, as GetTextSize measures an
-- Enum.Font. Whether a call waits for its face to load (the first call of a face the client has not loaded yields; a
-- call that cannot yield, from a metamethod, raises), GetTextBoundsParams' defaults and how Size and Width store, every
-- Enum.Font face against GetTextSize, faces no Enum.Font names, cloud families (rbxassetid://), sizes, widths that wrap,
-- newlines, RichText, and the errors. A server has no typesetting (--server). When a face finishes loading depends on the machine, so no line
-- prints the order of a yielding call against other threads.
local TextService = game:GetService("TextService")
local Families = "rbxasset://fonts/families/"

local function Params(Text, Face, Size, Width, Rich)
	local Made = Instance.new("GetTextBoundsParams")
	Made.Text = Text
	if Face then
		Made.Font = Face
	end
	if Size then
		Made.Size = Size
	end
	if Width then
		Made.Width = Width
	end
	if Rich ~= nil then
		Made.RichText = Rich
	end
	return Made
end

local function Show(Value)
	if typeof(Value) == "Vector2" then
		return `{P.f32(Value.X)} {P.f32(Value.Y)}`
	end
	return `{typeof(Value)} {tostring(Value)}`
end

local function Bounds(Made)
	local Ok, Result = pcall(function()
		return TextService:GetTextBoundsAsync(Made)
	end)
	return if Ok then Show(Result) else "error " .. P.err(Result)
end

-- a call from a metamethod, which cannot yield
local function FromMetamethod(Made)
	local Meta = setmetatable({}, {
		__index = function()
			return Show(TextService:GetTextBoundsAsync(Made))
		end,
	})
	local Ok, Result = pcall(function()
		return Meta.Bounds
	end)
	return if Ok then "ok " .. Result else "error " .. P.err(Result)
end

local function FaceText(Face)
	return `{string.gsub(Face.Family, "^" .. Families, "")} {Face.Weight.Name} {Face.Style.Name}`
end

-- Loading: the first call of a face waits for it, a second call does not, a face that resolves to a loaded one does not
do
	local Face = Font.fromEnum(Enum.Font.Bangers)
	local First = "pending"
	local Thread = coroutine.create(function()
		First = Bounds(Params("Hello", Face, 20))
	end)
	coroutine.resume(Thread)
	print("first call of a face:", coroutine.status(Thread), First)
	for _ = 1, 600 do
		if First ~= "pending" then
			break
		end
		task.wait()
	end
	print("first call returned:", First)
	local Second = "pending"
	local Again = coroutine.create(function()
		Second = Bounds(Params("Hello", Face, 20))
	end)
	coroutine.resume(Again)
	print("the same face again:", coroutine.status(Again), Second)
	print("the same face from a metamethod:", FromMetamethod(Params("Hello", Face, 20)))
end
print("a face not loaded, from a metamethod:", FromMetamethod(Params("Hello", Font.fromEnum(Enum.Font.Creepster), 20)))
for _ = 1, 30 do
	task.wait()
end
print("the same face 30 frames later:", FromMetamethod(Params("Hello", Font.fromEnum(Enum.Font.Creepster), 20)))
print("SourceSansPro Medium from a metamethod:", FromMetamethod(Params("Hello", Font.new(Families .. "SourceSansPro.json", Enum.FontWeight.Medium), 20)))
print("SourceSansPro Thin from a metamethod:", FromMetamethod(Params("Hello", Font.new(Families .. "SourceSansPro.json", Enum.FontWeight.Thin), 20)))
print("SourceSansPro Heavy from a metamethod:", FromMetamethod(Params("Hello", Font.new(Families .. "SourceSansPro.json", Enum.FontWeight.Heavy), 20)))
do
	local Ready, Waits = {}, {}
	for _, Item in Enum.Font:GetEnumItems() do
		local Ok, Face = pcall(Font.fromEnum, Item)
		if Ok and Item.Name ~= "Unknown" then
			local Outcome = FromMetamethod(Params("Hi", Face, 14))
			table.insert(if string.sub(Outcome, 1, 3) == "ok " then Ready else Waits, Item.Name)
		end
	end
	table.sort(Ready)
	print("Enum.Font faces ready:", table.concat(Ready, " "))
end
print("FredokaOne:", Bounds(Params("Hello", Font.fromEnum(Enum.Font.FredokaOne), 20)))
print("FredokaOne Bold from a metamethod:", FromMetamethod(Params("Hello", Font.new(Families .. "FredokaOne.json", Enum.FontWeight.Bold), 20)))
print("FredokaOne Italic from a metamethod:", FromMetamethod(Params("Hello", Font.new(Families .. "FredokaOne.json", Enum.FontWeight.Regular, Enum.FontStyle.Italic), 20)))

-- GetTextBoundsParams: defaults, and what Size and Width store
do
	local Made = Instance.new("GetTextBoundsParams")
	print("defaults:", `"{Made.Text}"`, FaceText(Made.Font), P.num(Made.Size), P.num(Made.Width), Made.RichText)
	print("default bounds:", Bounds(Made))
	local Sized = Params("Hello", Font.fromEnum(Enum.Font.FredokaOne))
	for _, Size in { 14.5, 14.99, 15.5, 0.5, 0.2, 0, -3, 99.9, 100.4, 500, 0 / 0, 2 ^ 31, math.huge, -math.huge, "12", "x" } do
		local Ok, Message = pcall(function()
			Sized.Size = Size
		end)
		print("Size =", P.num(Size), "reads", if Ok then P.num(Sized.Size) else "error " .. P.err(Message), "measures", Bounds(Sized))
	end
	for _, Width in { -3, 0.5, 99.5, math.huge, 0 / 0 } do
		Made.Width = Width
		print("Width =", P.num(Width), "reads", P.num(Made.Width))
	end
	print("returns:", P.try(function()
		return select("#", TextService:GetTextBoundsAsync(Params("Hi")))
	end))
end

-- Every Enum.Font face against GetTextSize (asked after the bounds, which wait for the face): the same measurement but for
-- SourceSansItalic, which GetTextSize measures upright
local Pangram = "The quick brown fox jumps over the lazy dog"
local Ascii = {}
for Code = 33, 126 do
	table.insert(Ascii, string.char(Code))
end
local Samples = { Pangram, table.concat(Ascii) }
local function Signature(Face)
	local Parts = {}
	for _, Text in Samples do
		for _, Size in { 14, 20, 48 } do
			table.insert(Parts, Bounds(Params(Text, Face, Size)))
		end
	end
	return table.concat(Parts, " | ")
end
local EnumFaces = {}
for _, Item in Enum.Font:GetEnumItems() do
	local Ok, Face = pcall(Font.fromEnum, Item)
	if not Ok or Item.Name == "Unknown" then
		continue
	end
	local Measured = Signature(Face)
	local Parts = {}
	for _, Text in Samples do
		for _, Size in { 14, 20, 48 } do
			table.insert(Parts, Show(TextService:GetTextSize(Text, Size, Item, Vector2.new(1e6, 1e6))))
		end
	end
	table.insert(EnumFaces, { Item = Item, Face = Face, Measured = Measured })
	print("Enum.Font." .. Item.Name, if Measured == table.concat(Parts, " | ") then "measures as GetTextSize does" else "measures otherwise")
end

-- Faces no Enum.Font names: a family without the weight or style measures with one it has
local Faces = {
	{ "FredokaOne.json", "Bold", "Normal" },
	{ "FredokaOne.json", "Heavy", "Italic" },
	{ "SourceSansPro.json", "Medium", "Normal" },
	{ "SourceSansPro.json", "Thin", "Normal" },
	{ "SourceSansPro.json", "ExtraBold", "Normal" },
	{ "SourceSansPro.json", "Heavy", "Normal" },
	{ "SourceSansPro.json", "Bold", "Italic" },
	{ "GothamSSm.json", "Light", "Normal" },
	{ "GothamSSm.json", "SemiBold", "Normal" },
	{ "BuilderSans.json", "Heavy", "Normal" },
	{ "BuilderSans.json", "SemiBold", "Normal" },
	{ "Bangers.json", "Bold", "Italic" },
	{ "Arial.json", "Regular", "Italic" },
	{ "Roboto.json", "Bold", "Normal" },
}
for _, Entry in Faces do
	local Face = Font.new(Families .. Entry[1], Enum.FontWeight[Entry[2]], Enum.FontStyle[Entry[3]])
	local Measured = Signature(Face)
	local Same = "no Enum.Font face"
	for _, Known in EnumFaces do
		if Known.Face.Family == Face.Family and Known.Measured == Measured then
			Same = "Enum.Font." .. Known.Item.Name
			break
		end
	end
	print("face", FaceText(Face), "measures as", Same)
end
print("FredokaOne Bold:", Bounds(Params("Hello world", Font.new(Families .. "FredokaOne.json", Enum.FontWeight.Bold), 20)))

-- Faces of their own, a weight a family lacks (Bold from SemiBold up, else Regular), and the family files a client has, their
-- paths read as Windows reads them
for _, Entry in { { "Montserrat.json", "SemiBold" }, { "GothamSSm.json", "SemiBold" }, { "Roboto.json", "Bold" }, { "SourceSansPro.json", "Heavy" } } do
	print("face", Entry[1], Entry[2], Bounds(Params("Hello world, Level 12", Font.new(Families .. Entry[1], Enum.FontWeight[Entry[2]]), 20)))
end
for _, Pair in {
	{ "Roboto.json ExtraBold Normal", "Roboto.json Bold Normal" },
	{ "Roboto.json ExtraLight Normal", "Roboto.json Regular Normal" },
	{ "Roboto.json Thin Normal", "Roboto.json Regular Normal" },
	{ "SourceSansPro.json ExtraBold Normal", "SourceSansPro.json Bold Normal" },
	{ "GrenzeGotisch.json SemiBold Italic", "GrenzeGotisch.json Bold Normal" },
	{ "Montserrat.json Regular Normal", "GothamSSm.json Regular Normal" },
	{ "LegacyArimo.json Bold Normal", "Arimo.json Bold Normal" },
	{ "BuilderMono.json Regular Normal", "Inconsolata.json Regular Normal" },
} do
	local Faces = {}
	for Index, Name in Pair do
		local Family, Weight, Style = string.match(Name, "^(%S+) (%S+) (%S+)$")
		Faces[Index] = Font.new(Families .. Family, Enum.FontWeight[Weight], Enum.FontStyle[Style])
	end
	print("face", Pair[1], "measures as", Pair[2], Signature(Faces[1]) == Signature(Faces[2]))
end
for _, Family in { "roboto.json", "ROBOTO.JSON", "Roboto.json ", "../families/Roboto.json", "Roboto", "Gotham.json", "SourceSans.json" } do
	print("family", `"{Family}"`, Bounds(Params("Hello world", Font.new(Families .. Family), 20)))
end
print("a family with no scheme:", Bounds(Params("Hi", Font.new("Roboto"))))

-- Cloud families (Roblox's font catalogue, rbxassetid://<id>: Poppins, Prompt, PT Serif, Rubik, Builder Mono): a client downloads
-- each face on its first call; a weight or style a family lacks measures as and loads the face it picks (Bold from SemiBold up,
-- else Regular, in the style asked, else the other); an id that is no asset raises after its load; texts of the same id load once
local Poppins = "rbxassetid://11702779409"
do
	local First = "pending"
	local Thread = coroutine.create(function()
		First = Bounds(Params("Hello", Font.new(Poppins, Enum.FontWeight.Bold), 20))
	end)
	coroutine.resume(Thread)
	print("first call of a cloud face:", coroutine.status(Thread), First)
	for _ = 1, 600 do
		if First ~= "pending" then
			break
		end
		task.wait()
	end
	print("first call returned:", First)
end
print("the same face from a metamethod:", FromMetamethod(Params("Hello", Font.new(Poppins, Enum.FontWeight.Bold), 20)))
print("its italic, not loaded, from a metamethod:", FromMetamethod(Params("Hello", Font.new(Poppins, Enum.FontWeight.Bold, Enum.FontStyle.Italic), 20)))
for _, Text in { Poppins .. " ", "rbxassetid:// 11702779409", "https://www.roblox.com/asset/?id=11702779409", "HTTPS://www.roblox.com/asset?id=11702779409", "rbxassetid://011702779409", "rbxassetid://11702779409&version=1" } do
	print("family", `"{Text}"`, "Bold from a metamethod:", FromMetamethod(Params("Hello", Font.new(Text, Enum.FontWeight.Bold), 20)))
end
local function Wait(Made)
	local Result = "pending"
	task.spawn(function()
		Result = Bounds(Made)
	end)
	for _ = 1, 600 do
		if Result ~= "pending" then
			break
		end
		task.wait()
	end
	return Result
end
local PTSerif = "rbxassetid://12187606624"
print("PT Serif Regular:", Wait(Params("Hello", Font.new(PTSerif, Enum.FontWeight.Regular), 20)))
for _, Weight in { "Thin", "Medium" } do
	print("PT Serif", Weight, "from a metamethod:", FromMetamethod(Params("Hello", Font.new(PTSerif, Enum.FontWeight[Weight]), 20)))
end
print("PT Serif SemiBold from a metamethod:", FromMetamethod(Params("Hello", Font.new(PTSerif, Enum.FontWeight.SemiBold), 20)))
print("PT Serif Bold:", Wait(Params("Hello", Font.new(PTSerif, Enum.FontWeight.Bold), 20)))
print("PT Serif ExtraBold from a metamethod:", FromMetamethod(Params("Hello", Font.new(PTSerif, Enum.FontWeight.ExtraBold), 20)))
print("PT Serif SemiBold Italic from a metamethod:", FromMetamethod(Params("Hello", Font.new(PTSerif, Enum.FontWeight.SemiBold, Enum.FontStyle.Italic), 20)))
for _, Entry in {
	{ "11702779409", "Bold", "Normal" },
	{ "11702779409", "Bold", "Italic" },
	{ "11702779409", "ExtraBold", "Normal" },
	{ "11702779409", "Medium", "Normal" },
	{ "12187607287", "ExtraBold", "Normal" },
	{ "12187606624", "Bold", "Normal" },
	{ "12187365977", "ExtraBold", "Normal" },
	{ "16658246179", "Regular", "Normal" },
} do
	local Face = Font.new("rbxassetid://" .. Entry[1], Enum.FontWeight[Entry[2]], Enum.FontStyle[Entry[3]])
	for _, Text in { "Hello world, Level 12", "Join Match", "x2 +5%" } do
		print("cloud", Entry[1], Entry[2], Entry[3], `"{Text}"`, Wait(Params(Text, Face, 20)))
	end
	print("cloud", Entry[1], Entry[2], Entry[3], "wraps", Bounds(Params("Hello world, Level 12", Face, 14, 60)))
end
for _, Pair in {
	{ "12187606624 ExtraLight Normal", "12187606624 Regular Normal" },
	{ "12187606624 SemiBold Italic", "12187606624 Bold Italic" },
	{ "12187365977 Thin Normal", "12187365977 Regular Normal" },
	{ "12187365977 Thin Normal", "12187365977 Light Normal" },
	{ "16658246179 Heavy Italic", "16658246179 Bold Normal" },
	{ "11702779409 SemiBold Normal", "11702779409 Bold Normal" },
} do
	local Faces = {}
	for Index, Name in Pair do
		local Id, Weight, Style = string.match(Name, "^(%S+) (%S+) (%S+)$")
		Faces[Index] = Font.new("rbxassetid://" .. Id, Enum.FontWeight[Weight], Enum.FontStyle[Style])
		Wait(Params("Hi", Faces[Index], 20))
	end
	print("cloud face", Pair[1], "measures as", Pair[2], Signature(Faces[1]) == Signature(Faces[2]))
end
for _, Text in { "rbxassetid://abc", "rbxassetid://0", "rbxassetid://", "rbxassetid://-5", "rbxassetid://99999999999999999999999" } do
	print("family", `"{Text}"`, "from a metamethod:", FromMetamethod(Params("Hi", Font.new(Text), 20)), "| a call:", Wait(Params("Hi", Font.new(Text), 20)), "| another weight from a metamethod:", FromMetamethod(Params("Hi", Font.new(Text, Enum.FontWeight.Bold), 20)))
end
for _, Text in { "RBXASSETID://11702779409", " rbxassetid://11702779409", "foo://11702779409", "11702779409" } do
	print("family", `"{Text}"`, Wait(Params("Hi", Font.new(Text), 20)))
end

-- FredokaOne: sizes, widths that wrap, texts
local Fredoka = Font.fromEnum(Enum.Font.FredokaOne)
for _, Size in { 8, 10, 13, 15, 16, 24, 36, 48, 100 } do
	print("size", Size, Bounds(Params("Hello", Fredoka, Size)))
end
local Long = "The quick brown fox jumps over the lazy dog and keeps running"
for _, Width in { 0, 1, 10, 40, 100, 150, 220, 1000, -10, math.huge, 99.5 } do
	local Measured = Bounds(Params(Long, Fredoka, 14, Width))
	local Frame = if Width > 0 then Width else 1e6
	print("width", P.num(Width), Measured, if Measured == Show(TextService:GetTextSize(Long, 14, Enum.Font.FredokaOne, Vector2.new(Frame, 1e6))) then "as GetTextSize" else "not as GetTextSize")
end
local Texts = { "", "\n", "a\nb", "Hello\n", "\nHello", "a\n\nb", "  Hello  ", "Hello ", " ", "Hello world again and again" }
for _, Text in Texts do
	for _, Width in { 0, 30 } do
		print("text", `"{Text}"`, Width, Bounds(Params(Text, Fredoka, 20, Width)))
	end
end
for _, Text in { "a\tb", "h\195\169llo", "\230\151\165\230\156\172", "a\rb" } do
	for _, Width in { 0, 30 } do
		local Measured = Bounds(Params(Text, Fredoka, 20, Width))
		local Frame = if Width > 0 then Width else 1e6
		print("text", `"{Text}"`, Width, if Measured == Show(TextService:GetTextSize(Text, 20, Enum.Font.FredokaOne, Vector2.new(Frame, 1e6))) then "as GetTextSize" else "not as GetTextSize")
	end
end

-- RichText: markup is read (tags, entities, <br/>), and markup that does not parse raises
for _, Text in { "Hello", "<b>Hello</b>", "a &amp; b", "<font size=\"30\">Big</font> small", "x<br/>y", "<b>Hello", "a < b" } do
	print("rich", `"{Text}"`, Bounds(Params(Text, Fredoka, 20, 0, false)), "|", Bounds(Params(Text, Fredoka, 20, 0, true)))
end

-- Errors
print("nil:", P.try(function()
	return TextService:GetTextBoundsAsync(nil)
end))
print("no argument:", P.try(function()
	return TextService:GetTextBoundsAsync()
end))
print("a Part:", P.try(function()
	return TextService:GetTextBoundsAsync(Instance.new("Part"))
end))
print("a table:", P.try(function()
	return TextService:GetTextBoundsAsync({})
end))
print("a string:", P.try(function()
	return TextService:GetTextBoundsAsync("Hello")
end))
print("a number:", P.try(function()
	return TextService:GetTextBoundsAsync(5)
end))
print("a '.' call:", P.try(function()
	return TextService.GetTextBoundsAsync(Params("Hi"))
end))
print("a '.' call with the service:", P.try(function()
	return Show(TextService.GetTextBoundsAsync(TextService, Params("Hi")))
end))
print("an empty family:", Bounds(Params("Hi", Font.new(""))))
print("a family that is no file:", Bounds(Params("Hi", Font.new(Families .. "NoSuchFamily.json"))))
print("destroyed params:", P.try(function()
	local Made = Params("Hello", Fredoka, 20)
	Made:Destroy()
	return Show(TextService:GetTextBoundsAsync(Made))
end))
print("a Font assigned an Enum.Font:", P.try(function()
	Instance.new("GetTextBoundsParams").Font = Enum.Font.SourceSans
end))
