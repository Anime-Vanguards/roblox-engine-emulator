-- What a GUI object's write costs by where it is, in a client and a server (cost.rs GUI_PLAIN): out of the DataModel, in a Folder of
-- it, and under a ScreenGui in it or out of it (ReplicatedStorage on a client, ServerStorage on a server, where nothing
-- replicates). os.clock around 200-20,000 rounds of two writes a sample, the rows sampled in turn, the least of 15 samples less an
-- empty loop's, against a write that changes nothing (a part's Transparency written what it holds). Only comparisons are printed: a
-- client pays about 0.08 us out of the DataModel, 0.10-0.12 in it and 0.19-0.24 under a ScreenGui there; a server 0.23-0.26 in it
-- and 0.30-0.34 under a ScreenGui.
P.sync()
local Store = game:GetService(if game:GetService("RunService"):IsServer() then "ServerStorage" else "ReplicatedStorage")
local Q = Instance.new("Part")
Q.Anchored = true
Q.Parent = workspace
Q.Transparency = 0.1
local function Folder(Parent)
	local F = Instance.new("Folder")
	F.Parent = Parent
	return F
end
local function Layer(Parent)
	local G = Instance.new("ScreenGui")
	G.Parent = Parent
	return G
end
local function Frame(Parent)
	local X = Instance.new("Frame")
	X.Parent = Parent
	return X
end
local function Writes(X)
	return function(N)
		local T = os.clock()
		for _ = 1, N do
			X.BackgroundTransparency = 0.1
			X.BackgroundTransparency = 0.2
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
	out = Writes(Frame(nil)),
	within = Writes(Frame(Folder(Store))),
	outLayer = Writes(Frame(Layer(Folder(nil)))),
	withinLayer = Writes(Frame(Layer(Folder(Store)))),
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
print("Frame BackgroundTransparency in the DataModel dearer than out of it by a quarter of a quiet write", Price.within - Price.out > Quiet / 4)
print("Frame BackgroundTransparency in the DataModel dearer than out of it by two quiet writes", Price.within - Price.out > 2 * Quiet)
print("Frame BackgroundTransparency under a ScreenGui in the DataModel dearer than in a Folder there by a quiet write", Price.withinLayer - Price.within > Quiet)
print("Frame BackgroundTransparency under a ScreenGui out of the DataModel dearer than with none above it by half a quiet write", Price.outLayer - Price.out > Quiet / 2)
