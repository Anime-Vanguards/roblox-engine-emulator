-- What a write costs in ReplicatedStorage against out of the DataModel, in a client and a server (cost.rs replicated_write): a
-- server spends more on a change its clients get (a Value's 0.1-0.2 us, a part's CFrame 0.5-0.6, an attribute 0.3), a client
-- 0.02-0.1 at most. os.clock around 200-20,000 rounds of two writes a sample, the least of 15 samples less an empty loop's, against
-- a write that changes nothing (a part's Transparency written what it holds). Only comparisons are printed.
P.sync()
local Inside = Instance.new("Folder")
Inside.Parent = game:GetService("ReplicatedStorage")
local Outside = Instance.new("Folder")
local function Made(Class, Parent)
	local X = Instance.new(Class)
	if Class == "Part" then
		X.Anchored = true
	end
	X.Parent = Parent
	return X
end
local Q = Made("Part", Inside)
Q.Transparency = 0.1
local ValueIn, ValueOut = Made("NumberValue", Inside), Made("NumberValue", Outside)
local PartIn, PartOut = Made("Part", Inside), Made("Part", Outside)
local AttributeIn, AttributeOut = Made("Folder", Inside), Made("Folder", Outside)
local CF1, CF2 = CFrame.new(0, 100, 0), CFrame.new(0, 101, 0)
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
	valueIn = function(N)
		local T = os.clock()
		for _ = 1, N do
			ValueIn.Value = 1
			ValueIn.Value = 2
		end
		return os.clock() - T
	end,
	valueOut = function(N)
		local T = os.clock()
		for _ = 1, N do
			ValueOut.Value = 1
			ValueOut.Value = 2
		end
		return os.clock() - T
	end,
	cframeIn = function(N)
		local T = os.clock()
		for _ = 1, N do
			PartIn.CFrame = CF1
			PartIn.CFrame = CF2
		end
		return os.clock() - T
	end,
	cframeOut = function(N)
		local T = os.clock()
		for _ = 1, N do
			PartOut.CFrame = CF1
			PartOut.CFrame = CF2
		end
		return os.clock() - T
	end,
	attributeIn = function(N)
		local T = os.clock()
		for _ = 1, N do
			AttributeIn:SetAttribute("A", 1)
			AttributeIn:SetAttribute("A", 2)
		end
		return os.clock() - T
	end,
	attributeOut = function(N)
		local T = os.clock()
		for _ = 1, N do
			AttributeOut:SetAttribute("A", 1)
			AttributeOut:SetAttribute("A", 2)
		end
		return os.clock() - T
	end,
}
-- one write's time: the least of 15 samples of about 2 ms each
local function Time(Name)
	local F = Rounds[Name]
	task.wait()
	local Per = F(100) / 100
	local N = math.clamp(math.floor(0.002 / math.max(Per, 1e-9)), 200, 20000)
	local Best = math.huge
	for _ = 1, 15 do
		task.wait()
		Best = math.min(Best, F(N) / N)
	end
	return Best / 2
end
local Empty = Time("empty")
local Quiet = Time("quiet") - Empty
local Price = {}
for _, Name in { "valueIn", "valueOut", "cframeIn", "cframeOut", "attributeIn", "attributeOut" } do
	Price[Name] = Time(Name) - Empty
end
print("NumberValue Value in ReplicatedStorage dearer than out of the DataModel by a quiet write", Price.valueIn - Price.valueOut > Quiet)
print("Part CFrame in ReplicatedStorage dearer than out of the DataModel by four quiet writes", Price.cframeIn - Price.cframeOut > 4 * Quiet)
print("SetAttribute in ReplicatedStorage dearer than out of the DataModel by two quiet writes", Price.attributeIn - Price.attributeOut > 2 * Quiet)
