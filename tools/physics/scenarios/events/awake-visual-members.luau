-- physics: frames=432 context=server tags=awake,sleep,weld,participation studio-version=0.747
-- Only one assembly enters Workspace at a time so its contribution to the shared count is observable.
game:GetService("Players").CharacterAutoLoads = false
workspace.Gravity = 0

local cases = {
	{ "Root", {} },
	{ "VisibleMass", { { false, false } } },
	{ "VisibleMassless", { { false, true } } },
	{ "ExcludedMass", { { true, false } } },
	{ "ExcludedMassless", { { true, true } } },
	{ "BothExcluded", { { true, false }, { true, true } } },
}
local active
local function read()
	local count = workspace:GetNumAwakeParts()
	if not active then return "empty " .. count end
	local root = active.root
	local linked = 0
	for _, part in active.followers do
		if part.AssemblyRootPart == root then linked += 1 end
	end
	return string.format("%s %d %d %s %.9g %.9g", active.name, count, linked, tostring(root.Anchored),
		root.Position.X, root.AssemblyLinearVelocity.X)
end

PH.note("creation-phase", math.round(workspace.DistributedGameTime * 240) % 4)
PH.note("initial", read())
for i, case in cases do
	local first = (i - 1) * 72
	local name, config = case[1], case[2]
	local model = Instance.new("Model")
	model.Name = name
	local root = PH.part({ Name = name .. "Root", Anchored = true, RootPriority = 127,
		Size = Vector3.one * 2, Position = Vector3.new(0, 100, i * 20) }, model)
	local followers = {}
	for j, flags in config do
		local part = PH.part({ Name = "Follower" .. j, RootPriority = -127,
			Size = Vector3.one * 2, Position = root.Position + Vector3.xAxis * (j * 3) }, model)
		part.Massless = flags[2]
		if flags[1] then part.CanCollide, part.CanTouch, part.CanQuery = false, false, false end
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1, weld.Parent = root, part, root
		table.insert(followers, part)
	end
	PH.at(first + 1, function()
		active = { name = name, root = root, followers = followers }
		model.Parent = workspace
		PH.trace(root, name)
		PH.note("entered", read())
	end)
	PH.at(first + 3, function()
		PH.note("before-unanchor", read())
		root.Anchored = false
		root:SetNetworkOwner(nil)
		root.AssemblyLinearVelocity = Vector3.xAxis * 12
		PH.note("wrote-motion", read())
	end)
	PH.at(first + 8, function()
		root.AssemblyLinearVelocity = Vector3.zero
		PH.note("wrote-rest", read())
	end)
	PH.at(first + 61, function()
		PH.note("before-wake", read())
		root.AssemblyLinearVelocity = -Vector3.xAxis * 12
		PH.note("wrote-wake", read())
	end)
	PH.at(first + 67, function()
		root.Anchored = true
		PH.note("wrote-anchor", read())
	end)
	PH.at(first + 70, function()
		model:Destroy()
		active = nil
		PH.note("removed", read())
	end)
end
local published = PH.watch(game:GetService("RunService").PostSimulation, "published", read)
PH.run(432)
published:Disconnect()
