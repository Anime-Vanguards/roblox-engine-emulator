-- physics: frames=112 context=server tags=awake,sleep,weld,anchored studio-version=0.747
-- The independent moving part stays awake while each operation changes a two-part assembly.
game:GetService("Players").CharacterAutoLoads = false
workspace.Gravity = 0
local run = game:GetService("RunService")
local storage = game:GetService("ReplicatedStorage")
local keeper = PH.part({ Name = "Keeper", Size = Vector3.one, Position = Vector3.new(0, 120, -100) })
keeper:SetNetworkOwner(nil)
keeper.AssemblyLinearVelocity = Vector3.xAxis * 6
PH.trace(keeper)
local cases = { "RootToggle", "RootAnchor", "MemberAnchor", "ExcludedAnchor", "MoveModel", "DetachRoot", "DetachMember", "DestroyModel" }
local active
local function read()
	local n = workspace:GetNumAwakeParts()
	if not active then return "empty " .. n end
	local a, b = active.a, active.b
	return string.format("%s %d %d %d %d %d", active.name, n, if a:IsDescendantOf(workspace) then 1 else 0,
		if b:IsDescendantOf(workspace) then 1 else 0, if a.Anchored then 1 else 0, if b.Anchored then 1 else 0)
end
PH.note("creation-phase", math.round(workspace.DistributedGameTime * 240) % 4)
for i, name in cases do
	local first = (i - 1) * 14
	local model = Instance.new("Model")
	model.Name = name
	local a = PH.part({ Name = name .. "Root", RootPriority = 127, Size = Vector3.one * 2, Position = Vector3.new(0, 120, i * 10) }, model)
	local b = PH.part({ Name = name .. "Member", RootPriority = -127, Size = Vector3.one * 2, Position = a.Position + Vector3.xAxis * 4 }, model)
	if name == "ExcludedAnchor" then b.CanCollide, b.CanTouch, b.CanQuery, b.Massless = false, false, false, true end
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1, weld.Parent = a, b, a
	PH.at(first + 1, function()
		PH.note("before-entry", read())
		active = { name = name, a = a, b = b }
		model.Parent = workspace
		a:SetNetworkOwner(nil)
		a.AssemblyLinearVelocity = Vector3.xAxis * 12
		PH.note("entered", read())
		PH.trace(a, name)
	end)
	PH.at(first + 5, function()
		PH.note("before-change", read())
		if name == "RootToggle" or name == "RootAnchor" then a.Anchored = true
		elseif name == "MemberAnchor" or name == "ExcludedAnchor" then b.Anchored = true
		elseif name == "MoveModel" then model.Parent = storage
		elseif name == "DetachRoot" then a.Parent = nil
		elseif name == "DetachMember" then b.Parent = nil
		else model:Destroy() end
		PH.note("changed", read())
		if name == "RootToggle" then
			a.Anchored = true
			PH.note("anchored-again", read())
			a.Anchored = false
			PH.note("released-same-step", read())
		end
	end)
	PH.at(first + 8, function()
		PH.note("before-restore", read())
		if name == "RootAnchor" then a.Anchored = false
		elseif name == "MemberAnchor" or name == "ExcludedAnchor" then b.Anchored = false
		elseif name == "MoveModel" then model.Parent = workspace
		elseif name == "DetachRoot" then a.Parent = model
		elseif name == "DetachMember" then b.Parent = model end
		PH.note("restored", read())
	end)
	PH.at(first + 12, function()
		if name ~= "DestroyModel" then model:Destroy() end
		PH.note("destroyed", read())
		active = nil
	end)
end
local published = PH.watch(run.PostSimulation, "published", read)
PH.run(112)
published:Disconnect()
