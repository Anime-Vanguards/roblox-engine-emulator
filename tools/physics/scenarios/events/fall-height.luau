-- physics: frames=65 context=server tags=fallen,limits studio-version=0.747
workspace.Gravity = 0
local height = workspace.FallenPartsDestroyHeight
PH.note("plane", height)
PH.note("enabled", tostring(workspace.FallHeightEnabled))
local function model(name, parent)
	local m = Instance.new("Model")
	m.Name, m.Parent = name, parent
	return m
end
local outer = model("Outer", workspace)
local inner = model("Inner", outer)
local label = Instance.new("StringValue")
label.Name, label.Parent = "Label", inner
local partial = model("Partial", workspace)
local function part(name, x, dy, size, anchored, parent)
	local p = PH.part({ Name = name, Position = Vector3.new(x, height + dy, 0), Size = Vector3.new(1, size, 1), Anchored = anchored, CanCollide = false }, parent)
	if not anchored then p:SetNetworkOwner(nil) end
	return p
end
local fixed = part("FixedBelow", 0, -10, 1, true, workspace)
local cross = part("Cross", 10, 2, 6, false, inner)
local equal = part("AtPlane", 20, 0, 1, false, workspace)
local below = part("JustBelow", 30, -0.125, 6, false, partial)
local kept = part("Kept", 40, 2, 1, true, partial)
local weldModel = model("Welded", workspace)
local high = part("High", 50, 2, 1, false, weldModel)
local low = part("Low", 50, -2, 1, false, weldModel)
local weld = Instance.new("WeldConstraint")
weld.Part0, weld.Part1, weld.Parent = high, low, high
local function ancestry(_, parent) return if parent then parent.Name else "-" end
for _, item in { outer, inner, label, partial, fixed, cross, equal, below, kept, weldModel, high, low, weld } do
	PH.watch(item.AncestryChanged, item.Name .. "-parent", ancestry)
	PH.watch(item.Destroying, item.Name .. "-destroying")
end
for _, p in { fixed, cross, equal, below, high, low } do PH.trace(p) end
PH.at(3, function() cross.AssemblyLinearVelocity = Vector3.new(0, -60, 0) end)
for _, frame in { 1, 4, 6, 12, 32, 63 } do
	PH.at(frame, function()
		local names = {}
		for _, p in { outer, inner, label, cross, equal, below, fixed, partial, high, low } do
			table.insert(names, if p.Parent then p.Parent.Name else "-")
		end
		PH.note("parents", table.concat(names, "/"))
	end)
end
PH.at(62, function()
	if cross.Parent == nil then
		local ok = pcall(function() cross.Position = Vector3.new(10, height + 10, 0); cross.Parent = partial end)
		PH.note("restore", ok)
	end
end)
PH.run()
