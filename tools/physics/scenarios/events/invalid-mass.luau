-- physics: frames=8 context=client tags=fallen,sleep studio-version=0.747
workspace.Gravity = 0
local run = game:GetService("RunService")
local good = PhysicalProperties.new(1, 0.5, 0, 100, 100)
local invalid = PhysicalProperties.new(0 / 0, 0.5, 0, 100, 100)
local parts = {}
local phase = "setup"

local function mask(...)
	local values = { ... }
	for i, value in values do
		values[i] = if value ~= value then "N" elseif math.abs(value) == math.huge then "I" else "F"
	end
	return table.concat(values)
end

local function read(part)
	local x, y, z, a, b, c, d, e, f, g, h, i = part.CFrame:GetComponents()
	local v, w = part.AssemblyLinearVelocity, part.AssemblyAngularVelocity
	local root = part.AssemblyRootPart
	return table.concat({ if part.Parent then part.Parent.Name else "-", if root then root.Name else "-",
		mask(x, y, z), mask(a, b, c, d, e, f, g, h, i), mask(v.X, v.Y, v.Z), mask(w.X, w.Y, w.Z) }, " ")
end

local function observe(part)
	table.insert(parts, part)
	local label = part.Name
	PH.watch(part.AncestryChanged, label .. "-parent", function(_, parent)
		return phase .. " " .. (if parent then parent.Name else "-") .. " " .. read(part)
	end)
	PH.watch(part.Destroying, label .. "-destroy", function() return phase end)
end

local function lane(label, index, rootProps, memberProps, visual, anchored)
	local pose = CFrame.new(index * 24, 128, 0) * CFrame.Angles(0.1, 0.4, -0.2)
	local root = PH.part({ Name = label, Size = Vector3.one * 2, CFrame = pose, Anchored = true,
		RootPriority = 127, CustomPhysicalProperties = rootProps })
	if memberProps then
		local member = PH.part({ Name = label .. "Member", Size = Vector3.one, CFrame = pose * CFrame.new(3, 0, 0),
			Anchored = false, Massless = visual, CanCollide = false, CanTouch = false, CanQuery = false,
			CustomPhysicalProperties = memberProps })
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1, weld.Parent = root, member, root
		observe(member)
	end
	root.Anchored = anchored
	if not anchored then
		root.AssemblyLinearVelocity = Vector3.new(2, 1, -3)
		root.AssemblyAngularVelocity = Vector3.new(0.25, -0.5, 0.75)
	end
	observe(root)
	return root
end

lane("BadRoot", 0, invalid, good, true, false)
lane("BadMember", 1, good, invalid, false, false)
lane("Excluded", 2, good, invalid, true, false)
local changed = lane("Changed", 3, good, nil, false, false)
local repaired = lane("Repaired", 4, good, nil, false, false)
local pinned = lane("Pinned", 5, invalid, nil, false, true)
local held = lane("Held", 6, good, nil, false, false)
local witness = PH.part({ Name = "Reference", Position = Vector3.new(300, 180, 0) })
PH.trace(witness)

local function sample(label)
	for _, part in parts do PH.note(part.Name .. "-" .. label, read(part)) end
end
sample("setup")
local post = run.PostSimulation:Connect(function()
	phase = "post"
	sample(phase)
end)
for n = 1, 8 do
	PH.at(n, function()
		phase = "pre"
		sample(phase)
		if n == 3 then
			changed.CustomPhysicalProperties = invalid
			repaired.CustomPhysicalProperties = invalid
			repaired.CustomPhysicalProperties = good
			held.CustomPhysicalProperties = invalid
			held.Anchored = true
			sample("inline")
		elseif n == 5 then
			pinned.Anchored = false
			held.Anchored = false
			sample("inline")
		end
	end)
end
PH.run()
post:Disconnect()
