-- What a Name write costs by class and by whether the instance is in the DataModel, in a client and a server (cost.rs
-- name_write): os.clock around 200-20,000 rounds of two writes a sample, the least of 15 samples less an empty loop's, against a
-- write that changes nothing (a part's Transparency written what it holds). Only comparisons are printed: a client spends about
-- 0.21 us inside for a Folder and 0.10 out of the DataModel; a server more on what replicates.
P.sync()
local Holder = Instance.new("Folder")
Holder.Parent = workspace
local Q = Instance.new("Part")
Q.Anchored = true
Q.Parent = Holder
Q.Transparency = 0.1
local FolderIn, FolderOut = Instance.new("Folder"), Instance.new("Folder")
FolderIn.Parent = Holder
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
	folderIn = function(N)
		local T = os.clock()
		for _ = 1, N do
			FolderIn.Name = "a"
			FolderIn.Name = "b"
		end
		return os.clock() - T
	end,
	folderOut = function(N)
		local T = os.clock()
		for _ = 1, N do
			FolderOut.Name = "a"
			FolderOut.Name = "b"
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
for _, Name in { "folderIn", "folderOut" } do
	Price[Name] = Time(Name) - Empty
end
print("Folder Name in the DataModel dearer than out of it by a quiet write", Price.folderIn - Price.folderOut > Quiet)
