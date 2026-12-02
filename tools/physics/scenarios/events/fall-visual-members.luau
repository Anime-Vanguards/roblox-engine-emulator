-- physics: frames=48 context=server tags=fallen,assembly studio-version=0.747
workspace.Gravity = 0
local run = game:GetService("RunService")
local storage = game:GetService("ReplicatedStorage")
local plane = workspace.FallenPartsDestroyHeight
local phase = "setup"
local watched = {}
local last = {}
local sequence = 0

local function vector(v)
	return string.format("%.9g %.9g %.9g", v.X, v.Y, v.Z)
end
local function pose(p)
	return string.format("%.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g", p.CFrame:GetComponents())
end
local function state(p)
	return table.concat({if p.Parent then p.Parent.Name else "-", pose(p), vector(p.AssemblyLinearVelocity), vector(p.AssemblyAngularVelocity)}, " ")
end
local function finiteMask(...)
	local bits = {}
	for i = 1, select("#", ...) do
		local x = select(i, ...)
		bits[i] = if x == x and math.abs(x) < math.huge then "F" else "N"
	end
	return table.concat(bits)
end
local function observe(p)
	table.insert(watched, p)
	PH.watch(p.AncestryChanged, p.Name .. "-parent", function(_, parent)
		sequence += 1
		PH.note(p.Name .. "-at-parent", state(p))
		return string.format("%d %s %s", sequence, phase, if parent then parent.Name else "-")
	end)
	PH.watch(p.Destroying, p.Name .. "-destroy", function() return phase end)
end
local function assembly(label, x, rootHeight, followerHeight, anchored, hidden)
	local root = PH.part({Name = label .. "Root", Size = Vector3.one * 2,
		Position = Vector3.new(x, rootHeight, 0), Anchored = anchored, RootPriority = 127, CanCollide = false,
		CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0)})
	local child = PH.part({Name = label .. "Follower", Size = Vector3.one,
		Position = Vector3.new(x, followerHeight, 0), Massless = true, RootPriority = -127,
		CanCollide = false})
	child.CanTouch, child.CanQuery = not hidden, not hidden
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1, weld.Parent = root, child, root
	if not anchored then root:SetNetworkOwner(nil) end
	PH.note(label .. "-flags", string.format("%s %s %s", tostring(child.CanCollide), tostring(child.CanTouch), tostring(child.CanQuery)))
	observe(root)
	observe(child)
	return root, child
end

PH.trace(PH.part({Name = "Marker", Position = Vector3.new(0, 256, 96), Anchored = true}))
local roots = {}
roots[1] = assembly("RootCross", 20, plane + 0.125, plane + 6.125, false, true)
roots[2] = assembly("HiddenCross", 40, plane + 6.125, plane + 0.125, false, true)
roots[3] = assembly("VisibleCross", 60, plane + 6.125, plane + 0.125, false, false)
roots[4] = assembly("Above", 80, plane + 96, plane + 102, false, true)
assembly("Anchored", 100, plane + 2, plane - 1, true, true)
local driven = assembly("Driven", 0, 128, 132, false, true)
local target = PH.part({Name = "Target", Size = Vector3.one, Position = Vector3.new(10, 128, -10), Anchored = true, CanCollide = false})
local rocket = Instance.new("RocketPropulsion")
rocket.Target, rocket.TargetRadius = target, 1
rocket.MaxThrust, rocket.MaxSpeed, rocket.ThrustP, rocket.ThrustD = 4000, 30, 5, 0.001
rocket.CartoonFactor, rocket.TurnP, rocket.TurnD, rocket.MaxTorque = 0, 64, 16, Vector3.one * 16
rocket.Parent = driven

local function sample()
	for _, p in watched do
		local l, w = p.AssemblyLinearVelocity, p.AssemblyAngularVelocity
		local value = table.concat({if p.Parent then p.Parent.Name else "-", finiteMask(p.CFrame:GetComponents()),
			finiteMask(l.X, l.Y, l.Z, w.X, w.Y, w.Z)}, " ")
		local key = p.Name .. "-" .. phase
		if last[key] ~= value then
			last[key] = value
			PH.note(key, value)
		end
	end
end
local post = run.PostSimulation:Connect(function() phase = "post"; sample() end)
for frame = 1, 48 do PH.at(frame, function() phase = "pre"; sample() end) end
PH.at(5, function()
	for _, root in roots do root.AssemblyLinearVelocity = -Vector3.yAxis * 60 end
	rocket:Fire()
end)
PH.at(44, function()
	for _, p in watched do
		PH.note(p.Name .. "-held", state(p))
		if not p.Parent then p.Parent = storage end
	end
end)
PH.at(46, function()
	for _, p in watched do PH.note(p.Name .. "-after", state(p)) end
end)
PH.run()
post:Disconnect()
