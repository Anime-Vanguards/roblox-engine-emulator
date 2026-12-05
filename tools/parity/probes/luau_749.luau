-- What Luau 0.749 and the live client's Luau flags with it change for a game script: `while local` (the binding takes the
-- condition's value each iteration, the loop ends at the first falsy one), table.create and table.clear as fast calls (with the
-- library's answers where the fast call declines), string.gsub's direct search for a pattern with no special characters, a
-- value kept through a loop the compiler unrolls or a call it inlines, and the allocation error that names what was too big.
local Counter = 3
local Seen = {}
local function Next()
	Counter -= 1
	if Counter < 0 then
		return nil
	end
	return Counter
end
while local Value = Next() do
	table.insert(Seen, tostring(Value))
end
print("while-local " .. table.concat(Seen, " "))

local Iterations = 0
while local N = (Iterations < 2) and Iterations or false do
	Iterations += 1
	print("while-local-number " .. type(N) .. " " .. N)
end
print("while-local-zero " .. Iterations)

local Entered = false
while local Never = false do
	Entered = true
end
print("while-local-false " .. tostring(Entered))

local X = "outer"
local Ran = false
while local X = (not Ran) and "inner" or false do
	Ran = true
	print("while-local-inner " .. X)
end
print("while-local-outer " .. X)

local Items = { "a", "b", "c" }
local Index = 0
local Closures = {}
while local Item = Items[Index + 1] do
	Index += 1
	table.insert(Closures, function()
		return Item
	end)
end
local Captured = {}
for _, Function in Closures do
	table.insert(Captured, Function())
end
print("while-local-captures " .. table.concat(Captured, " "))

Index = 0
Seen = {}
while local Item = Items[Index + 1] do
	Index += 1
	if Item == "b" then
		continue
	end
	table.insert(Seen, Item)
end
print("while-local-continue " .. table.concat(Seen, " "))

Index = 0
while local Item = Items[Index + 1] do
	Index += 1
	if Item == "b" then
		break
	end
end
print("while-local-break " .. Index)

-- table.create and table.clear
local function Show(Table)
	local Parts = {}
	for Key, Value in Table do
		table.insert(Parts, tostring(Key) .. "=" .. tostring(Value))
	end
	table.sort(Parts)
	return #Table .. " {" .. table.concat(Parts, ",") .. "}"
end
print("create-fill " .. Show(table.create(3, "x")))
print("create-empty " .. Show(table.create(4)))
print("create-zero " .. Show(table.create(0, "x")))
local Two = tonumber("2")
print("create-run-time " .. Show(table.create(Two, true)))
print("create-fraction " .. P.try(function()
	return Show(table.create(2.7, 1))
end))
print("create-string " .. P.try(function()
	return Show(table.create("3", 0))
end))
print("create-negative " .. P.try(function()
	return table.create(-1)
end))
print("create-huge " .. P.try(function()
	return table.create(2 ^ 31)
end))
print("create-nil " .. P.try(function()
	return table.create(nil)
end))
print("create-nan " .. P.try(function()
	return table.create(0 / 0)
end))
print("create-pcall " .. P.try(table.create, -1))
local Cleared = { 1, 2, 3, A = 1 }
table.clear(Cleared)
print("clear " .. Show(Cleared))
Cleared[1] = "again"
print("clear-reuse " .. Show(Cleared))
print("clear-frozen " .. P.try(function()
	table.clear(table.freeze({ 1 }))
end))
print("clear-results " .. P.try(function()
	return table.clear({ 1 })
end))
print("clear-string " .. P.try(function()
	table.clear("x")
end))
print("clear-none " .. P.try(function()
	table.clear()
end))

-- string.gsub
local function Gsub(Label, ...)
	print("gsub " .. Label .. " " .. P.try(string.gsub, ...))
end
Gsub("plain", "hello world hello", "hello", "bye")
Gsub("plain-max", "aaaa", "a", "b", 2)
Gsub("plain-max-zero", "aaaa", "a", "b", 0)
Gsub("plain-max-negative", "aaaa", "a", "b", -1)
Gsub("whole-match", "aXbXc", "X", "%0%0")
Gsub("percent", "a.b", "b", "%%")
Gsub("bad-escape", "ab", "b", "%2")
Gsub("bad-escape-no-match", "ab", "z", "%2")
Gsub("number", "x1x", "x", 5)
Gsub("function", "abab", "ab", string.upper)
Gsub("function-false", "abab", "ab", function()
	return false
end)
Gsub("function-number", "abab", "b", function()
	return 7
end)
Gsub("function-table", "abab", "b", function()
	return {}
end)
Gsub("function-error", "ab", "a", function()
	error("boom", 0)
end)
Gsub("table", "a-b", "a", { a = "A" })
Gsub("table-miss", "a-b", "b", {})
Gsub("adjacent", "aaa", "aa", "X")
Gsub("overlap", "ababab", "aba", "X")
Gsub("empty-replacement", "a,b,c", ",", "")
Gsub("not-found", "abc", "zz", "y")
Gsub("longer-than-source", "ab", "abc", "y")
Gsub("whole-source", "abc", "abc", "y")
Gsub("anchored", "aa", "^a", "b")
Gsub("dot", "a.b", ".", "x")
Gsub("escaped-dot", "a.b", "%.", "x")
Gsub("close-paren", "a)b", ")", "x")
Gsub("bracket", "a]b", "]", "x")
Gsub("zero-byte", "a\0b\0c", "\0", "-")
Gsub("replacement-type", "ab", "a", true)
Gsub("empty-pattern", "ab", "", "-")
Gsub("number-pattern", "a1b11", 1, "-")

-- a value kept through a loop the compiler unrolls, and through a call it inlines
local Result
for i = 1, 2 do
	Result = if i == 2 then {} else nil
end
print("unrolled-table " .. type(Result))
local Result2
for i = 1, 2 do
	Result2 = if i == 1 then 123 else {}
end
print("unrolled-table-second " .. type(Result2))
local function Identity(Value)
	return Value
end
local function Kind(On)
	return type(Identity(if On then { Flag = true } else nil))
end
print("inlined-table " .. Kind(false) .. " " .. Kind(true))
local function Sum(Count)
	local Total = 0
	for i = 1, 2 do
		for j = 1, if i == 1 then Count else 3 do
			Total += j
		end
	end
	return Total
end
print("unrolled-trip-count " .. Sum(4) .. " " .. Sum(1))

-- the allocation error names what was too big and the limit
print("buffer-too-big " .. P.try(buffer.create, 2 ^ 30 + 1))
print("buffer-size-wraps " .. P.try(buffer.create, 2 ^ 31))
