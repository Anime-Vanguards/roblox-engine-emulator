-- What a write costs in the DataModel against out of it, in a client and a server alike (cost.rs DATA_MODEL_WRITE,
-- part_in_data_model, ATTRIBUTE_OUT_OF_DATA_MODEL): an instance in a Folder of ReplicatedStorage on a client and ServerStorage on a
-- server (where nothing replicates) against one with no parent. os.clock around 200-20,000 rounds of two writes a sample, the rows
-- sampled in turn, the least of 15 samples less an empty loop's, against a write that changes nothing (a part's Transparency
-- written what it holds). Only comparisons are printed: a Value's write costs 0.02-0.05 us more in the DataModel, a part's CFrame
-- out of the Workspace 0.12-0.15, an attribute 0.06-0.09.
P.sync()
local Store = game:GetService(if game:GetService("RunService"):IsServer() then "ServerStorage" else "ReplicatedStorage")
local Inside = Instance.new("Folder")
Inside.Parent = Store
local Q = Instance.new("Part")
Q.Anchored = true
Q.Parent = workspace
Q.Transparency = 0.1
local function Made(Class, Parent)
	local X = Instance.new(Class)
	if Class == "Part" then
		X.Anchored = true
	end
	X.Parent = Parent
	return X
end
local ValueIn, ValueOut = Made("NumberValue", Inside), Made("NumberValue", nil)
local PartIn, PartOut = Made("Part", Inside), Made("Part", nil)
local AttributeIn, AttributeOut = Made("Folder", Inside), Made("Folder", nil)
local CF1, CF2 = CFrame.new(0, 100, 0), CFrame.new(0, 101, 0)
local function Values(X)
	return function(N)
		local T = os.clock()
		for _ = 1, N do
			X.Value = 1
			X.Value = 2
		end
		return os.clock() - T
	end
end
local function CFrames(X)
	return function(N)
		local T = os.clock()
		for _ = 1, N do
			X.CFrame = CF1
			X.CFrame = CF2
		end
		return os.clock() - T
	end
end
local function Attributes(X)
	return function(N)
		local T = os.clock()
		for _ = 1, N do
			X:SetAttribute("A", 1)
			X:SetAttribute("A", 2)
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
	valueIn = Values(ValueIn),
	valueOut = Values(ValueOut),
	cframeIn = CFrames(PartIn),
	cframeOut = CFrames(PartOut),
	attributeIn = Attributes(AttributeIn),
	attributeOut = Attributes(AttributeOut),
}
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
print("NumberValue Value in the DataModel dearer than out of it by a quarter of a quiet write", Price.valueIn - Price.valueOut > Quiet / 4)
print("Part CFrame out of the Workspace in the DataModel dearer than out of it by two quiet writes", Price.cframeIn - Price.cframeOut > 2 * Quiet)
print("SetAttribute in the DataModel dearer than out of it by a quiet write", Price.attributeIn - Price.attributeOut > Quiet)
