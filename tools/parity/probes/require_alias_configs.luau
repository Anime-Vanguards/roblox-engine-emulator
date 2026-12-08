-- parity: identity=4
-- What a `.config` may return for its aliases to count, and what it may run: a config of a wrong shape, that raises, yields or
-- returns other than one value defines nothing (silently); alias names (their characters, case, duplicates, `@`, a NUL); the keys
-- besides `aliases` that are checked (`languagemode`, `lint`, `globals`) and the ones that are not; the reduced environment it runs
-- in. Writing Source needs identity 4.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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
local Root = Folder("ParityConfigs", ReplicatedStorage)
Make("A", "return 'outer'", Folder("OuterLib", Root))
Make(".config", Aliases([[Lib = "./OuterLib", Outer = "./OuterLib"]]), Root)
local Index = 0
-- a case folder with its own .config source, an InnerLib and a SecondLib
local function Case(Source)
	Index += 1
	local C = Folder("Case" .. Index, Root)
	Make("A", "return 'inner'", Folder("InnerLib", C))
	Make("A", "return 'second'", Folder("SecondLib", C))
	Make(".config", Source, C)
	return Caller(C)
end
-- whether a config of this source is valid: its `Lib` alias wins over the outer one
local function Valid(Label, Source)
	print(Label .. ": " .. Try(Case(Source), "@Lib/A"))
end
local function WithLuau(Extra)
	return "return { luau = { " .. Extra .. (if Extra == "" then "" else ", ") .. "aliases = { Lib = './InnerLib' } } }"
end

print("-- shapes")
for _, Shape in {
	{ "nothing", "" },
	{ "returns-nil", "return nil" },
	{ "returns-number", "return 1" },
	{ "returns-string", "return 'x'" },
	{ "empty-table", "return {}" },
	{ "luau-number", "return { luau = 1 }" },
	{ "luau-empty", "return { luau = {} }" },
	{ "aliases-number", "return { luau = { aliases = 1 } }" },
	{ "aliases-top", "return { aliases = { Lib = './InnerLib' } }" },
	{ "good", "return { luau = { aliases = { Lib = './InnerLib' } } }" },
	{ "upper-Luau", "return { Luau = { aliases = { Lib = './InnerLib' } } }" },
	{ "upper-Aliases", "return { luau = { Aliases = { Lib = './InnerLib' } } }" },
	{ "two-values", "return { luau = { aliases = { Lib = './InnerLib' } } }, 2" },
	{ "second-value-nil", "return { luau = { aliases = { Lib = './InnerLib' } } }, nil" },
	{ "errors", "error('boom') return { luau = { aliases = { Lib = './InnerLib' } } }" },
	{ "syntax", "return {" },
	{ "yields", "coroutine.yield() return { luau = { aliases = { Lib = './InnerLib' } } }" },
	{ "yields-in-pcall", "pcall(coroutine.yield) return { luau = { aliases = { Lib = './InnerLib' } } }" },
	{ "yields-in-coroutine","local c = coroutine.wrap(function() coroutine.yield(1) return 2 end) c() c() return { luau = { aliases = { Lib = './InnerLib' } } }" },
	{ "metatable-root", "return setmetatable({}, { __index = { luau = { aliases = { Lib = './InnerLib' } } } })" },
	{ "metatable-luau", "return { luau = setmetatable({}, { __index = { aliases = { Lib = './InnerLib' } } }) }" },
	{ "metatable-aliases", "return { luau = { aliases = setmetatable({}, { __index = { Lib = './InnerLib' } }) } }" },
	{ "frozen", "return table.freeze({ luau = table.freeze({ aliases = table.freeze({ Lib = './InnerLib' }) }) })" },
	{ "value-number", "return { luau = { aliases = { Lib = './InnerLib', N = 5 } } }" },
	{ "value-boolean", "return { luau = { aliases = { Lib = './InnerLib', N = true } } }" },
	{ "value-table", "return { luau = { aliases = { Lib = './InnerLib', N = {} } } }" },
	{ "only-value-number", "return { luau = { aliases = { Lib = 5 } } }" },
	{ "key-number", "return { luau = { aliases = { Lib = './InnerLib', [1] = './InnerLib' } } }" },
	{ "key-boolean", "return { luau = { aliases = { Lib = './InnerLib', [true] = './InnerLib' } } }" },
	{ "array", "return { luau = { aliases = { './InnerLib' } } }" },
} do
	print(Shape[1] .. ": " .. Try(Case(Shape[2]), "@Lib/A") .. " | " .. Try(Case(Shape[2]), "@N") .. " | " .. Try(Case(Shape[2]), "@1"))
end

print("-- other keys")
for _, Extra in {
	[[languagemode = "strict"]], [[languagemode = "nonstrict"]], [[languagemode = "nocheck"]], [[languagemode = "Strict"]], [[languagemode = "garbage"]], [[languagemode = ""]], [[languagemode = 5]], [[languagemode = true]], [[languagemode = {}]],
	[[languageMode = "strict"]], [[languageMode = 5]], [[languageMode = "garbage"]], [[LanguageMode = 5]],
	[[lint = {}]], [[lint = { ["*"] = true }]], [[lint = { ["*"] = false }]], [[lint = { UnknownGlobal = true }]], [[lint = { Nonsense = true }]], [[lint = { UnknownGlobal = 5 }]], [[lint = { UnknownGlobal = "x" }]], [[lint = { UnknownGlobal = "true" }]], [[lint = { [1] = true }]], [[lint = 5]], [[lint = "x"]], [[lint = true]], [[lint = { unknownglobal = true }]], [[lint = { UnknownGlobal = true, ["*"] = false }]],
	[[lintErrors = true]], [[lintErrors = 5]], [[lintErrors = "x"]], [[typeErrors = true]], [[typeErrors = 5]], [[typeErrors = "x"]],
	[[globals = {}]], [[globals = { "a" }]], [[globals = { "a", "b" }]], [[globals = { 5 }]], [[globals = { "a", false }]], [[globals = { a = "b" }]], [[globals = 5]], [[globals = "x"]],
	[[foo = 1]], [[foo = {}]], [[foo = "x"]], [[foo = true]], [[foo = { a = 1 }]], [[foo = { 1, 2 }]], [[foo = { [1] = 1, a = 2 }]], [[foo = 0/0]], [[foo = math.huge]], [[foo = function() end]], [[foo = print]], [[foo = { f = print }]], [[foo = vector.create(1, 2, 3)]], [[foo = buffer.create(1)]], [[foo = coroutine.create(print)]], [[foo = newproxy()]], [[foo = { [true] = 1 }]], [[foo = { [{}] = 1 }]], [[["a b"] = 1]], [[[1] = 1]], [[[true] = 1]],
	[[languagemode = "strict", lint = { ["*"] = true }, typeErrors = true, lintErrors = true, globals = { "x" }]],
	"",
} do
	Valid(Extra, WithLuau(Extra))
end
for _, Rule in { "UnknownGlobal", "DeprecatedGlobal", "GlobalUsedAsLocal", "LocalShadow", "SameLineStatement", "MultiLineStatement", "LocalUnused", "FunctionUnused", "ImportUnused", "BuiltinGlobalWrite", "PlaceholderRead", "UnreachableCode", "UnknownType", "ForRange", "UnbalancedAssignment", "ImplicitReturn", "DuplicateLocal", "FormatString", "TableLiteral", "UninitializedLocal", "DuplicateFunction", "DeprecatedApi", "TableOperations", "DuplicateCondition", "MisleadingAndOr", "CommentDirective", "IntegerParsing", "ComparisonPrecedence", "RedundantNativeAttribute", "Unknown", "UNKNOWNGLOBAL", "LocalShadowing", "Shadow" } do
	Valid("lint rule " .. Rule, WithLuau("lint = { " .. Rule .. " = true }"))
end
for _, Source in {
	"other = 5", "[1] = 5", "[true] = 5", "other = function() end", "other = {}", "['a b'] = 5", "languagemode = 5", "Luau = 5", "aliases = 5", "rojo = { x = 1 }", "luau2 = {}",
} do
	Valid("root " .. Source, "return { luau = { aliases = { Lib = './InnerLib' } }, " .. Source .. " }")
end
Valid("two luau keys, the last wins", "return { luau = { aliases = { Lib = './InnerLib' } }, luau = { aliases = { Lib = './SecondLib' } } }")
Valid("another-case key first", "return { Luau = { aliases = { Lib = './SecondLib' } }, luau = { aliases = { Lib = './InnerLib' } } }")

print("-- names")
for _, Name in { "", " ", "a b", " lead", "trail ", "a/b", "a\\b", "@a", "a@b", ".", "..", "...", ".hidden", "a.b", "a-b", "a_b", "a:b", "a*b", "a?b", "a\"b", "a<b", "a|b", "a+b", "a#b", "a%b", "a$b", "a!b", "a~b", "a,b", "a;b", "a=b", "a(b", "a[b", "a{b", "a&b", "a'b", "a`b", "a^b", "a\tb", "a\nb", "\u{e9}", "A\u{c9}", "9", "x" .. string.rep("y", 300), "-", "_", "@", "@@", "a@", "@a@", "@@a", "a@@", "_@", "-@", ".@" } do
	local Call = Case(string.format("return { luau = { aliases = { Lib = './InnerLib', [%q] = './SecondLib' } } }", Name))
	local Lib = Try(Call, "@Lib/A")
	local Own = Try(Call, "@" .. Name .. "/A")
	print(string.format("name %q: Lib %s | own %s", if #Name > 20 then "long" else Name, Lib, if #Name > 20 then string.sub(Own, 1, 12) else Own))
end
for _, Name in { "self", "Self", "game", "GAME", "rbx", "roblox", "std", "lune", "luau", "engine", "plugin", "server", "script", "test" } do
	local Call = Case(string.format("return { luau = { aliases = { Lib = './InnerLib', [%q] = './SecondLib' } } }", Name))
	print(Name .. ": Lib " .. Try(Call, "@Lib/A") .. " | own " .. Try(Call, "@" .. Name .. "/A"))
end
print("-- names that differ only in case")
do
	for _, Pairs in {
		{ { "b", "OuterLib" }, { "B", "InnerLib" } },
		{ { "B", "InnerLib" }, { "b", "OuterLib" } },
		{ { "aB", "OuterLib" }, { "Ab", "InnerLib" }, { "AB", "SecondLib" }, { "ab", "InnerLib" } },
		{ { "ab", "InnerLib" }, { "AB", "SecondLib" }, { "Ab", "InnerLib" }, { "aB", "OuterLib" } },
		{ { "x1", "OuterLib" }, { "X1", "InnerLib" }, { "x1", "SecondLib" } },
		{ { "Lib", "InnerLib" }, { "lib", "SecondLib" } },
		{ { "lib", "SecondLib" }, { "Lib", "InnerLib" } },
		{ { "LIB", "InnerLib" }, { "Lib", "SecondLib" }, { "lib", "OuterLib" } },
	} do
		local Body = {}
		for _, Pair in Pairs do
			table.insert(Body, string.format("[%q] = './%s'", Pair[1], Pair[2]))
		end
		Index += 1
		local C = Folder("Case" .. Index, Root)
		Make("A", "return 'inner'", Folder("InnerLib", C))
		Make("A", "return 'second'", Folder("SecondLib", C))
		Make("A", "return 'outer'", Folder("OuterLib", C))
		Make(".config", Aliases(table.concat(Body, ", ")), C)
		local Call = Caller(C)
		print(table.concat(Body, ", ") .. " => " .. Try(Call, "@" .. Pairs[1][1] .. "/A") .. " | " .. Try(Call, "@" .. string.lower(Pairs[1][1]) .. "/A"))
	end
end
print("-- a NUL ends a name and a value")
do
	for _, Body in {
		[[["a\0b"] = "./SecondLib"]],
		[[["c\0"] = "./SecondLib", Other = "./SecondLib"]],
		[[["\0d"] = "./SecondLib", Other = "./SecondLib"]],
		[[Lib = "./InnerLib\0x"]],
		[[Lib = ".\0"]],
	} do
		local Call = Case(Aliases(Body))
		print(Body .. ": " .. Try(Call, "@a/A") .. " | " .. Try(Call, "@c/A") .. " | " .. Try(Call, "@d/A") .. " | " .. Try(Call, "@Other/A") .. " | " .. Try(Call, "@Lib/A"))
	end
end

print("-- the environment")
do
	local Names = { "game", "workspace", "script", "plugin", "shared", "_G", "require", "task", "Instance", "Enum", "Vector3", "CFrame", "UDim2", "typeof", "type", "tostring", "tonumber", "print", "warn", "error", "assert", "pcall", "xpcall", "select", "pairs", "ipairs", "next", "unpack", "rawget", "rawset", "rawlen", "rawequal", "setmetatable", "getmetatable", "getfenv", "setfenv", "loadstring", "newproxy", "math", "string", "table", "coroutine", "bit32", "utf8", "os", "debug", "buffer", "vector", "wait", "spawn", "delay", "tick", "time", "elapsedTime", "settings", "UserSettings", "stats", "version", "Random", "DateTime", "TweenInfo", "Rect", "Ray", "NumberRange", "BrickColor", "Font", "Color3", "Game", "Workspace", "ypcall", "collectgarbage", "gcinfo", "printidentity", "load", "_VERSION", "Axes", "Faces", "NumberSequence", "Vector2", "UDim", "Region3", "PhysicalProperties", "SharedTable", "RaycastParams", "OverlapParams", "Stats", "LoadLibrary", "dofile", "loadfile", "Delay", "Spawn", "Wait", "Version", "Players" }
	local List = {}
	for _, Name in Names do
		table.insert(List, "out = out .. \"" .. Name .. "=\" .. type(" .. Name .. ") .. \",\"")
	end
	local Call = Case("local out = \"\" " .. table.concat(List, " ") .. " return { luau = { aliases = { Lib = \"./\" .. out } } }")
	print(Try(Call, "@Lib/A"))
	local function Probe(Label, Expression)
		print(Label .. ": " .. Try(Case("return { luau = { aliases = { Lib = './' .. tostring(" .. Expression .. ") } } }"), "@Lib/A"))
	end
	for _, Library in { "string", "os", "debug", "math", "table", "coroutine", "bit32", "utf8", "buffer", "vector" } do
		Probe(Library .. " keys", "(function() local k = {} for name in next, " .. Library .. " do table.insert(k, name) end table.sort(k) return table.concat(k, ',') end)()")
	end
	Probe("environment keys", [[(function() local k = {} for name in next, getfenv(1) do table.insert(k, tostring(name)) end table.sort(k) return table.concat(k, ",") end)()]])
	Probe("environment frozen", [[(function() local env = getfenv(1) return tostring(table.isfrozen(env)) .. tostring(getmetatable(env)) end)()]])
	Probe("chunk name", [[debug.info(1, "s")]])
	Probe("_G", [[type(_G) .. tostring(rawequal(_G, getfenv(1))) .. tostring(rawequal(_G._G, _G)) .. tostring(table.isfrozen(_G))]])
	Probe("typeof", [[typeof(vector.create(1, 2, 3)) .. typeof(1) .. typeof({}) .. typeof(buffer.create(1)) .. typeof(newproxy())]])
	Probe("_G is not the game's", [[rawget(_G, "ParityShared")]])
	Probe("a global write", [[(function() local ok, e = pcall(function() Foo = 1 end) return tostring(ok) .. tostring(e) end)()]])
	Probe("yieldable", [[(function() return tostring(coroutine.isyieldable()) end)()]])
	Probe("loadstring", [[(function() return tostring((pcall(function() return loadstring("return 1")() end))) end)()]])
	Probe("os.time", [[(function() return tostring((pcall(os.time))) end)()]])
	Probe("vector", [[(function() local ok, v = pcall(function() return vector.create(1, 2, 3) end) return tostring(ok) .. typeof(v) end)()]])
	Probe("typeof Vector3", [[(function() local ok, v = pcall(function() return typeof(Vector3.new(1, 2, 3)) end) return tostring(ok) .. tostring(v) end)()]])
end
