-- physics: frames=5 context=client tags=fallen studio-version=0.747
workspace.Gravity = 0
local run = game:GetService("RunService")
local bad = PhysicalProperties.new(0 / 0, 0.5, 0, 100, 100)
local good = PhysicalProperties.new(1, 0.5, 0, 100, 100)
local rows, parts = {}, {}

local function number(v)
	if v ~= v then return "N" end
	return string.format("%.9g", v)
end

local function read(p)
	local values = { p.CFrame:GetComponents() }
	local v, w = p.AssemblyLinearVelocity, p.AssemblyAngularVelocity
	for _, component in { v.X, v.Y, v.Z, w.X, w.Y, w.Z } do table.insert(values, component) end
	for i, value in values do values[i] = number(value) end
	return (if p.Parent then p.Parent.Name else "-") .. " " .. table.concat(values, " ")
end

for _, timing in { "Born", "Changed" } do
	for _, form in { "Single", "Pair" } do
		for _, motion in { "Still", "Spinning" } do
			local label = timing .. form .. motion
			local pose = CFrame.new(#rows * 16, 160, 0) * CFrame.Angles(0.1, 0.4, -0.2)
			local root = PH.part({ Name = label, Size = Vector3.one * 2, CFrame = pose, Anchored = true,
				RootPriority = 127, CustomPhysicalProperties = if timing == "Born" then bad else good })
			if form == "Pair" then
				local other = PH.part({ Name = label .. "Member", CFrame = pose * CFrame.new(4, 0, 0),
					Size = Vector3.one, RootPriority = -127, CustomPhysicalProperties = good })
				local weld = Instance.new("WeldConstraint")
				weld.Part0, weld.Part1, weld.Parent = root, other, root
				table.insert(parts, other)
			end
			root.Anchored = false
			if motion == "Spinning" then
				root.AssemblyLinearVelocity = Vector3.new(2, 1, -3)
				root.AssemblyAngularVelocity = Vector3.new(0.25, -0.5, 0.75)
			end
			table.insert(parts, root)
			table.insert(rows, { root = root, timing = timing })
		end
	end
end

PH.trace(PH.part({ Name = "Reference", Position = Vector3.new(300, 180, 0) }))
local function sample(label)
	for _, p in parts do PH.note(p.Name .. "-" .. label, read(p)) end
end
local post = run.PostSimulation:Connect(function() sample("post") end)
for n = 1, 5 do
	PH.at(n, function()
		sample("pre")
		if n == 3 then
			for _, row in rows do
				if row.timing == "Changed" then row.root.CustomPhysicalProperties = bad end
			end
			sample("inline")
		end
	end)
end
PH.run()
post:Disconnect()
