-- parity: identity=4
-- What a `.config` alias's value names: relative paths from the config's parent, `@game/...` absolute, a path jump that fails, and an
-- alias that names another alias (looked up above the config that holds it, only in lower case, `detected alias cycle` for itself).
-- Writing Source needs identity 4.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local function Folder(Name, Parent)
	local F = Instance.new("Folder")
	F.Name = Name
	F.Parent = Parent
	return F
end
local function Make(Name, Source, Parent, Class)
	local Script = Instance.new(Class or "ModuleScript")
	Script.Name = Name
	Script.Source = Source
	Script.Parent = Parent
	return Script
end
local function Try(Function, ...)
	local Results = table.pack(pcall(Function, ...))
	return (if Results[1] then "ok " else "error ") .. P.err(Results[2])
end
local CallerSource = "return function(p) return require(p) end"
local function Caller(Parent, Name)
	return require(Make(Name or "Caller", CallerSource, Parent))
end
local function Aliases(Body)
	return "return { luau = { aliases = { " .. Body .. " } } }"
end
local function Ask(Call, Label, ...)
	local Parts = {}
	for _, Path in { ... } do
		table.insert(Parts, string.format("%q", Path) .. " " .. Try(Call, Path))
	end
	print(Label .. ": " .. table.concat(Parts, " | "))
end
local function Libs(Parent, ...)
	for _, Name in { ... } do
		Make("A", "return '" .. Name .. "'", Folder(Name, Parent))
	end
end

local Root = Folder("ParityValues", ReplicatedStorage)
Libs(Root, "OuterLib")
Make(".config", Aliases([[Lib = "./OuterLib", Outer = "./OuterLib"]]), Root)
local Index = 0
local function Case(Body)
	Index += 1
	local C = Folder("Case" .. Index, Root)
	Libs(C, "InnerLib", "SecondLib")
	Make(".config", Aliases(Body), C)
	return Caller(C), C
end

print("-- values")
for _, Value in { "", ".", "..", "./", "../", "./.", "./..", "../..", ".\\", ".\\InnerLib", "..\\", "./InnerLib", "./InnerLib/", "./InnerLib//", "./InnerLib/A", "./InnerLib/A/..", "./InnerLib/../SecondLib", "../OuterLib", "InnerLib", "InnerLib/A", "/InnerLib", "\\InnerLib", "/", "\\", "//", "C:/x", "~/x", " ./InnerLib", "./InnerLib ", "./ ", "x:y", "./Missing", "./Missing/x", "../Missing", "../../../../../../x", "../../..", "./InnerLib/../../../../../..", "./InnerLib\\A", "./InnerLib\\..\\SecondLib", "./InnerLib/..\\SecondLib", "..x", ".x", "...", ".../x", ".InnerLib", "InnerLib/./", "./InnerLib\0x", ".\0" } do
	local Call = Case(string.format("Lib = %q, Good = './InnerLib'", Value))
	print(string.format("value %q: A %s | bare %s | up %s | good %s", Value, Try(Call, "@Lib/A"), Try(Call, "@Lib"), Try(Call, "@Lib/.."), Try(Call, "@Good/A")))
end

print("-- absolute")
for _, Value in { "@game", "@game/", "@GAME", "@Game", "@Game/ReplicatedStorage/ParityValues/OuterLib", "@game/ReplicatedStorage/ParityValues/OuterLib", "@game//ReplicatedStorage/ParityValues/OuterLib", "@game/ReplicatedStorage/./ParityValues/OuterLib", "@game\\ReplicatedStorage\\ParityValues\\OuterLib", "@game/ReplicatedStorage/Missing", "@game/..", "@game/ReplicatedStorage/..", "@game/ReplicatedStorage/../.." } do
	local Call = Case(string.format("Lib = %q", Value))
	print(string.format("value %q: A %s | bare %s | up %s", Value, Try(Call, "@Lib/A"), Try(Call, "@Lib"), Try(Call, "@Lib/..")))
end

print("-- aliases that name aliases")
for _, Value in { "@self", "@self/InnerLib", "@Self/InnerLib", "@Outer", "@Outer/A", "@outer", "@outer/", "@outer/A", "@Lib", "@lib/x", "@Nope", "@nope", "@", "@/x", "@rbx", "@roblox", "@std/x", "@good", "@Good" } do
	local Call = Case(string.format("Lib = %q, Good = './InnerLib'", Value))
	print(string.format("value %q: A %s | bare %s | good %s", Value, Try(Call, "@Lib/A"), Try(Call, "@Lib"), Try(Call, "@Good/A")))
end

print("-- aliases across configs")
do
	local Top = Folder("Top", Root)
	Libs(Top, "TopLib")
	Make(".config", Aliases([[Top = "./TopLib", Chain = "@top", TopOnly = "./TopLib", Dup = "./TopLib", X = "./TopLib", Q = "./TopLib"]]), Top)
	local Mid = Folder("Mid", Top)
	Libs(Mid, "MidLib")
	Make(".config", Aliases([[Dup = "./MidLib", MidOnly = "./MidLib", MidChain = "@top", Loop = "@loop", Ping = "@pong", Y = "@x", R = "@q", S = "@s"]]), Mid)
	local Deep = Folder("Deep", Mid)
	Libs(Deep, "DeepLib")
	Make(".config", Aliases([[A = "@dup", B = "@midonly", C = "@top", D = "@chain", E = "@midchain", F = "@toponly", Dup = "@dup", Loop = "@loop", Pong = "@ping", Zip = "@zap/A", Zap = "./DeepLib", X = "@y", Q = "@r", T = "@s"]]), Deep)
	Ask(Caller(Deep), "deep", "@A/A", "@B/A", "@C/A", "@D/A", "@E/A", "@F/A", "@Dup/A", "@Loop/A", "@Pong/A", "@Zip", "@Zap/A", "@X/A", "@Q/A", "@T/A")
	Ask(Caller(Mid, "MidCaller"), "mid", "@Dup/A", "@MidOnly/A", "@Loop/A", "@Ping/A", "@MidChain/A", "@Chain/A", "@Y/A")
	local Deeper = Folder("Deeper", Deep)
	Make(".config", Aliases([[Z = "@x", W = "@y"]]), Deeper)
	Ask(Caller(Deeper, "DeeperCaller"), "deeper", "@Z/A", "@W/A", "@X/A")
end

print("-- aliases that name aliases, with no config above")
do
	local C = Folder("ParityValuesBare", Workspace)
	Libs(C, "InnerLib")
	Make(".config", Aliases([[Lib = "@Foo/A", Lib2 = "@foo", Lib3 = "@", Lib4 = "@/x", Lib5 = "@FOO", Lib6 = "@game", Lib7 = "@self", Lib8 = "@rbx", Lib9 = "@Game/x", Ok = "./InnerLib"]]), C)
	local Call = Caller(C)
	for _, Name in { "Lib", "Lib2", "Lib3", "Lib4", "Lib5", "Lib6", "Lib7", "Lib8", "Lib9", "Ok" } do
		Ask(Call, Name, "@" .. Name .. "/A")
	end
end
