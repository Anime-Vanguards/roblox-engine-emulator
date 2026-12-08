-- parity: identity=4
-- Require aliases from `.config` ModuleScripts: which config a path's alias is looked up in (the requiring script's parent upwards,
-- the first child named exactly `.config`, a ModuleScript, the nearest that defines the name), when a config is read again, what an
-- alias no config defines raises, the names the engine reserves, and that a `.config` is no module to require. What a config may
-- return and what its values name are in require_alias_configs and require_alias_values. Writing Source needs identity 4.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local LogService = game:GetService("LogService")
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
local function Clean(Text)
	return (string.gsub(tostring(Text), "0x%x+", "ADDR"))
end
local function Try(Function, ...)
	local Results = table.pack(pcall(Function, ...))
	return (if Results[1] then "ok " else "error ") .. Clean(P.err(Results[2]))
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
-- libraries that return their own name, to tell which alias a require took
local function Libs(Parent, ...)
	for _, Name in { ... } do
		Make("A", "return '" .. Name .. "'", Folder(Name, Parent))
	end
end

-- no config anywhere above
local Bare = Folder("ParityBare", Workspace)
local BareCall = Caller(Bare)
Ask(BareCall, "no config", "@Lib/A", "@LIB", "@Self/x", "@", "@Nope")
print("job without a script " .. Try(require, "@Nope/x"))
local Orphan = require(Make("Orphan", CallerSource, nil))
Ask(Orphan, "orphan", "@Lib/A", "./x")
Ask(BareCall, "reserved without a config", "@rbx", "@rbx/A", "@rbx/", "@rbx/a/b", "@Rbx", "@roblox", "@ROBLOX/x", "@std", "@std/x", "@lune", "@plugin")

local Root = Folder("ParityAlias", ReplicatedStorage)
Libs(Root, "RootLib", "Second")
Make("Module", "return 'Root.Module'", Root)
local Config = Make(".config", Aliases([[Lib = "./RootLib", One = "./RootLib/A", Here = "./", Up = "../", Abs = "@game/ReplicatedStorage/ParityAlias/RootLib", Miss = "./Missing/Deep"]]), Root)
local Sub = Folder("Sub", Root)
local Call = Caller(Folder("Deeper", Sub))
Ask(Call, "lookup", "@Lib/A", "@lib/A", "@LIB/A", "@Lib/a", "@Lib", "@One", "@One/x", "@Here/Module", "@Up/ParityAlias/Module", "@Up", "@Abs/A", "@Miss/x", "@Miss", "@Nope/x", "@NoPe", "@", "@/x", "@Lib/", "@Lib//A", "@Lib\\A", "@Lib/A/..", "@Lib/A/../A", "@Lib/..", "@Lib/../Module", "@Here/..", "@Here")
Ask(Call, "reserved with a config", "@rbx", "@rbx/A", "@roblox", "@std/x", "@lune", "@plugin", "@self", "@game")

-- requiring a .config
print("instance " .. Try(require, Config))
print("by a script " .. Try(Call, Config))
Ask(Call, "by path", "../../.config", "@Here/.config", "@Lib/../.config", "@game/ReplicatedStorage/ParityAlias/.config", "../../.config/x", "@Here/.config/Child")
Ask(Caller(Root, "RootCaller"), "by path from beside it", "./.config")
Make("Inner", "return 'under a config'", Config)
Ask(Call, "a child of a config", "@Here/.config/Inner")
print("loose " .. Try(require, Make(".config", "return 1", nil)))
print("loose in a folder " .. Try(require, Make(".config", "return 1", Folder("Loose", nil))))
local Spare = Make(".config", "return 1", ReplicatedStorage)
print("spare " .. Try(require, Spare))
Spare.Name = "Renamed"
print("renamed " .. Try(require, Spare))
Spare:Destroy()
local Cached = Make("Cached", "return 'cached'", Root)
print("module " .. Try(require, Cached))
Cached.Name = ".config"
print("the same renamed " .. Try(require, Cached))
Cached.Name = "Cached"
print("named back " .. Try(require, Cached))

-- which config is read
do
	local C = Folder("Precedence", Root)
	Libs(C, "InnerLib", "SecondLib")
	Make(".config", Aliases([[Lib = "./InnerLib", Only = "./InnerLib"]]), C)
	local Deep = Folder("Deep", C)
	Libs(Deep, "DeepLib")
	Make(".config", Aliases([[Other = "./DeepLib"]]), Deep)
	Ask(Caller(Deep, "DeepCaller"), "nearest lacks the name", "@Lib/A", "@Other/A")
	local Invalid = Folder("Invalid", C)
	Make(".config", "return 5", Invalid)
	Ask(Caller(Invalid, "C2"), "an invalid one is skipped", "@Lib/A", "@Nope/A")
	local Override = Folder("Override", C)
	Libs(Override, "OverLib")
	Make(".config", Aliases([[Lib = "./OverLib"]]), Override)
	Ask(Caller(Override, "C3"), "nearest wins", "@Lib/A")
	local Module = Make("Module", CallerSource, C)
	Make(".config", Aliases([[Lib = "./SecondLib", ModuleOnly = "./SecondLib"]]), Module)
	Ask(require(Module), "a script's own config child is not read", "@Lib/A", "@ModuleOnly/A")
	Ask(require(Make("Child", CallerSource, Module)), "a child of a script with a config", "@Lib/A", "@ModuleOnly/A")
	Ask(Caller(C, "Sibling"), "a sibling", "@Lib/A", "@ModuleOnly/A")
	Ask(Caller(Make(".config", Aliases([[Lib = "./InnerLib", Only = "./InnerLib"]]), Folder("Inside", C)), "InsideCaller"), "under the config itself", "@Lib/A", "@Only/A")
end
print("-- what counts as a config")
for _, V in { { ".config", "Script" }, { ".config", "LocalScript" }, { ".config", "Folder" }, { ".config", "Configuration" }, { ".Config", "ModuleScript" }, { ".CONFIG", "ModuleScript" }, { "config", "ModuleScript" }, { ".config ", "ModuleScript" }, { " .config", "ModuleScript" }, { ".config.luau", "ModuleScript" }, { ".luaurc", "ModuleScript" }, { "init.config", "ModuleScript" }, { ".config", "ModuleScript" } } do
	local C = Folder("Kind", Root)
	Libs(C, "InnerLib")
	if V[2] == "Folder" or V[2] == "Configuration" then
		Instance.new(V[2], C).Name = V[1]
	else
		Make(V[1], Aliases([[Lib = "./InnerLib"]]), C, V[2])
	end
	C.Name = "Kind" .. V[1] .. V[2]
	print(string.format("%q %s: %s", V[1], V[2], Try(Caller(C), "@Lib/A")))
end
print("-- the first child named .config is the one")
do
	local function Case(Label, ...)
		local C = Folder("First", Root)
		Libs(C, "FirstLib", "SecondLib")
		for _, Child in { ... } do
			if Child[1] == "Folder" then
				Instance.new("Folder", C).Name = ".config"
			else
				Make(Child[3] or ".config", Aliases(string.format([[Lib = "./%s"]], Child[2])), C, Child[1])
			end
		end
		print(Label .. ": " .. Try(Caller(C), "@Lib/A"))
	end
	Case("two modules", { "ModuleScript", "FirstLib" }, { "ModuleScript", "SecondLib" })
	Case("an invalid one first", { "ModuleScript", "SecondLib" })
	Case("a folder, then a module", { "Folder" }, { "ModuleScript", "SecondLib" })
	Case("a script, then a module", { "Script", "FirstLib" }, { "ModuleScript", "SecondLib" })
	Case("a module, then a script", { "ModuleScript", "FirstLib" }, { "Script", "SecondLib" })
	Case("another name, then a config", { "ModuleScript", "FirstLib", "Config" }, { "ModuleScript", "SecondLib" })
	local C = Folder("Moved", Root)
	Libs(C, "FirstLib", "SecondLib")
	Make(".config", Aliases([[Lib = "./FirstLib", FirstOnly = "./FirstLib"]]), C)
	local Second = Make(".config", Aliases([[Lib = "./SecondLib", SecondOnly = "./SecondLib"]]), C)
	local MovedCall = Caller(C)
	Ask(MovedCall, "second config", "@Lib/A", "@FirstOnly/A", "@SecondOnly/A")
	Second.Parent = nil
	Second.Parent = C
	Ask(MovedCall, "second moved to the end", "@Lib/A", "@FirstOnly/A", "@SecondOnly/A")
end

-- a config applies to the next require
do
	local C = Folder("Reread", Root)
	Libs(C, "InnerLib", "SecondLib")
	local Cfg = Make(".config", Aliases([[Lib = "./InnerLib"]]), C)
	local Mover = Caller(C)
	local function Step(Label)
		print(Label .. ": " .. Try(Mover, "@Lib/A"))
	end
	Step("first")
	Cfg.Source = Aliases([[Lib = "./SecondLib"]])
	Step("source changed")
	Cfg.Source = "return 5"
	Step("source invalid")
	Cfg.Source = Aliases([[Lib = "./InnerLib"]])
	Step("source back")
	Cfg.Name = "Renamed"
	Step("renamed away")
	Cfg.Name = ".config"
	Step("renamed back")
	Cfg.Parent = nil
	Step("parent nil")
	Cfg.Parent = C
	Step("parent back")
	Cfg:Destroy()
	Step("destroyed")
	local Outer = Make(".config", Aliases([[Lib = "./SecondLib"]]), Root)
	Step("a config above")
	Outer:Destroy()
	Make(".config", Aliases([[Lib = "./InnerLib"]]), C)
	Step("a config again")
end
do
	local C = Folder("Moves", Root)
	Libs(C, "InnerLib", "SecondLib")
	Make(".config", Aliases([[Lib = "./InnerLib"]]), C)
	local Other = Folder("Other", Root)
	Libs(Other, "InnerLib", "SecondLib")
	Make(".config", Aliases([[Lib = "./SecondLib"]]), Other)
	local Module = Make("Mover", CallerSource, C)
	local Mover = require(Module)
	print("mover before: " .. Try(Mover, "@Lib/A"))
	Module.Parent = Other
	print("mover after: " .. Try(Mover, "@Lib/A"))
end

-- a config's source runs once per text
do
	local C = Folder("Once", Root)
	Libs(C, "InnerLib")
	local Source = [[return { luau = { aliases = { Lib = "./InnerLib" .. tostring(os.clock()) .. tostring(math.random()) } } }]]
	local Cfg = Make(".config", Source, C)
	local Once = Caller(C)
	local function Seen(Call_)
		return string.match(Try(Call_ or Once, "@Lib/A"), "InnerLib[%d%.]+")
	end
	local First = Seen()
	print("again " .. tostring(Seen() == First))
	task.wait(0.5)
	print("after a wait " .. tostring(Seen() == First))
	print("another caller " .. tostring(Seen(Caller(Folder("Elsewhere", C))) == First))
	Cfg.Source = Source
	print("the same source set " .. tostring(Seen() == First))
	Cfg.Source = Source .. " "
	local Second = Seen()
	print("a changed source " .. tostring(Second ~= First))
	Cfg.Source = Source
	print("the text again " .. tostring(Seen() == First))
	Cfg.Source = Source .. " "
	print("the other text again " .. tostring(Seen() == Second))
	local Twin = Folder("Twin", Root)
	Libs(Twin, "InnerLib")
	Make(".config", Source, Twin)
	print("another instance, the same text " .. tostring(Seen(Caller(Twin)) == First))
	Cfg.Name = "x"
	Cfg.Name = ".config"
	print("renamed away and back " .. tostring(Seen() == Second))
	local Clone = Cfg:Clone()
	Cfg:Destroy()
	Clone.Parent = C
	print("a clone " .. tostring(Seen() == Second))
end

-- a config at a service, at the DataModel, and in a tree of its own
do
	local Far = Folder("Far", Root)
	Libs(Far, "FarLib")
	local FarCall = Caller(Far)
	local RS = Make(".config", Aliases([[RsAlias = "./ParityAlias/RootLib", RsUp = "../Workspace", Lib = "./Nope"]]), ReplicatedStorage)
	Ask(FarCall, "service config", "@RsAlias/A", "@RsUp", "@Lib/A")
	RS:Destroy()
	local GameConfig = Make(".config", Aliases([[GameAlias = "./ReplicatedStorage/ParityAlias/RootLib", GameUp = "../x"]]), game)
	Ask(FarCall, "game config", "@GameAlias/A", "@GameUp/A")
	Ask(Caller(Workspace, "WsCaller"), "a caller in another service", "@GameAlias/A")
	GameConfig:Destroy()
	Ask(FarCall, "game config gone", "@GameAlias/A")
	local Loose = Folder("Loose", nil)
	Libs(Loose, "LooseLib")
	Make(".config", Aliases([[Lib = "./LooseLib"]]), Loose)
	Ask(Caller(Loose), "a tree outside the DataModel", "@Lib/A", "@Nope/A")
	Ask(Caller(Folder("Sub", Loose), "SubCaller"), "its subfolder", "@Lib/A")
end

-- a config's own output
do
	local C = Folder("Output", Root)
	Libs(C, "InnerLib")
	Make(".config", [[print("config-print") warn("config-warn") error("config-error") return { luau = { aliases = { Lib = "./InnerLib" } } }]], C)
	local Before = #LogService:GetLogHistory()
	print("a config that raises: " .. Try(Caller(C), "@Lib/A"))
	task.wait(0.2)
	print("log entries " .. (#LogService:GetLogHistory() - Before))
	local D = Folder("Printing", Root)
	Libs(D, "InnerLib")
	Make(".config", [[print("config-print") return { luau = { aliases = { Lib = "./InnerLib" } } }]], D)
	Before = #LogService:GetLogHistory()
	print("a config that prints: " .. Try(Caller(D), "@Lib/A"))
	task.wait(0.2)
	print("log entries " .. (#LogService:GetLogHistory() - Before))
end
