-- Which members cost a server more to replicate than others (cost.rs REPLICATED_DEARER): each write in ReplicatedStorage against the
-- same in ServerStorage (a client, which has no ServerStorage of its own to write in, against one with no parent), less what a
-- part's Transparency or a NumberValue's Value costs more there. os.clock around 200-20,000 rounds of two writes a sample, the rows
-- sampled in turn, the least of 15 samples less an empty loop's, against a write that changes nothing (a part's Transparency written
-- what it holds). Only comparisons are printed: with a client a server spends 0.17-0.19 us more on most writes it replicates, 0.34-0.38
-- on a part's Color, 0.375-0.40 on its Anchored, 0.31-0.345 on an ObjectValue's Value (with no client 0.12, 0.31, 0.33 and 0.165: r-engine's
-- server run has none).
P.sync()
local Server = game:GetService("RunService"):IsServer()
local Replicated = Instance.new("Folder")
Replicated.Parent = game:GetService("ReplicatedStorage")
local Other = Instance.new("Folder")
Other.Parent = if Server then game:GetService("ServerStorage") else nil
local Q = Instance.new("Part")
Q.Anchored = true
Q.Parent = workspace
Q.Transparency = 0.1
local Target = Instance.new("Folder")
local C1, C2 = Color3.new(1, 0, 0), Color3.new(0, 1, 0)
local function Writes(Class, Parent, Property, A, B)
	local X = Instance.new(Class)
	if Class == "Part" then
		X.Anchored = true
	end
	X.Parent = Parent
	return function(N)
		local T = os.clock()
		for _ = 1, N do
			X[Property] = A
			X[Property] = B
		end
		return os.clock() - T
	end
end
local Rounds = {
	empty = function(N)
		local T = os.clock()
		for _ = 1, N do
		end
		return os.clock() - T
	end,
	quiet = function(N)
		local T = os.clock()
		for _ = 1, N do
			Q.Transparency = 0.1
			Q.Transparency = 0.1
		end
		return os.clock() - T
	end,
}
for _, Row in {
	{ "transparency", "Part", "Transparency", 0.1, 0.2 },
	{ "color", "Part", "Color", C1, C2 },
	{ "anchored", "Part", "Anchored", true, false },
	{ "number", "NumberValue", "Value", 1, 2 },
	{ "object", "ObjectValue", "Value", Target, nil },
} do
	Rounds[Row[1] .. "Replicated"] = Writes(Row[2], Replicated, Row[3], Row[4], Row[5])
	Rounds[Row[1] .. "Other"] = Writes(Row[2], Other, Row[3], Row[4], Row[5])
end
-- each row's one write: the least of 15 samples of about 2 ms each, the rows sampled in turn, less an empty loop's
local Names = {}
for Name in Rounds do
	table.insert(Names, Name)
end
table.sort(Names)
task.wait()
local Most = 0
for _, Name in Names do
	Most = math.max(Most, Rounds[Name](100) / 100)
end
local N = math.clamp(math.floor(0.002 / math.max(Most, 1e-9)), 200, 20000)
local Best = {}
for _ = 1, 15 do
	task.wait()
	for _, Name in Names do
		Best[Name] = math.min(Best[Name] or math.huge, Rounds[Name](N) / N)
	end
end
local Price = {}
for _, Name in Names do
	Price[Name] = (Best[Name] - Best.empty) / 2
end
local Quiet = Price.quiet
local function More(Row)
	return Price[Row .. "Replicated"] - Price[Row .. "Other"]
end
print("Part Color dearer in ReplicatedStorage than its Transparency by two quiet writes", More("color") - More("transparency") > 2 * Quiet)
print("Part Anchored dearer in ReplicatedStorage than its Transparency by three quiet writes", More("anchored") - More("transparency") > 3 * Quiet)
print("ObjectValue Value dearer in ReplicatedStorage than a NumberValue's by half a quiet write", More("object") - More("number") > Quiet / 2)
