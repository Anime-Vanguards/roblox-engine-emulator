-- physics: frames=46 context=server tags=fallen,assembly studio-version=0.747
workspace.Gravity = 0
local run = game:GetService("RunService")
local storage = game:GetService("ReplicatedStorage")
local plane = workspace.FallenPartsDestroyHeight
local cases = {}
local order = 0
local function number(n) return string.format("%.9g", n) end
local function values(...)
	local out = {}
	for i = 1, select("#", ...) do out[i] = number(select(i, ...)) end
	return table.concat(out, " ")
end
local function snapshot(p)
	local v, w = p.AssemblyLinearVelocity, p.AssemblyAngularVelocity
	return table.concat({if p.Parent then p.Parent.Name else "-", values(p.CFrame:GetComponents()),
		values(v.X, v.Y, v.Z, w.X, w.Y, w.Z)}, " ")
end
local function make(label, x, rootHeight, otherHeight, density, massless, reversed, offline, ordinaryPriority)
	local model = Instance.new("Model")
	model.Name, model.Parent = label, if offline then storage else workspace
	local function part(name, y, d, priority)
		return PH.part({Name = name, Position = Vector3.new(x, y, 0), Size = Vector3.one * 2,
			RootPriority = priority, CanCollide = false, CustomPhysicalProperties = PhysicalProperties.new(d, 0, 0)}, model)
	end
	local a = part("A", rootHeight, 1, if ordinaryPriority then 0 else 127)
	local b = part("B", otherHeight, density, if ordinaryPriority then 0 else -127)
	b.Massless = massless
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1, weld.Parent = if reversed then b else a, if reversed then a else b, a
	if offline then model.Parent = workspace end
	a:SetNetworkOwner(nil)
	local info = {name = label, a = a, b = b}
	table.insert(cases, info)
	for _, p in {a, b} do
		PH.watch(p.AncestryChanged, label .. p.Name .. "-parent", function(_, parent)
			order += 1
			PH.note(label .. p.Name .. "-at-parent", snapshot(p))
			return string.format("%d %s", order, if parent then parent.Name else "-")
		end)
		PH.watch(p.Destroying, label .. p.Name .. "-destroy", function() return "destroy" end)
	end
	local actual = a.AssemblyRootPart
	PH.note(label .. "-assembly", table.concat({if actual then actual.Name else "-", number(a.AssemblyMass),
		number(a.AssemblyCenterOfMass.Y), number(a.Position.Y), number(b.Position.Y)}, " "))
	return info
end

PH.trace(PH.part({Name = "Marker", Position = Vector3.new(0, 256, 96), Anchored = true}))
local moving = {
	make("RootLow", 20, plane + 0.125, plane + 6.125, 1, false),
	make("RootHigh", 40, plane + 6.125, plane + 0.125, 1, false),
	make("HeavyLow", 60, plane + 6.125, plane + 0.125, 3, false),
	make("HeavyHigh", 80, plane + 0.125, plane + 6.125, 3, false),
	make("MasslessLow", 100, plane + 6.125, plane + 0.125, 1, true),
	make("Reversed", 120, plane + 6.125, plane + 0.125, 1, false, true),
}
make("LiveLow", 140, plane + 2, plane - 2, 1, false)
make("ReadyLow", 160, plane + 2, plane - 2, 1, false, false, true)
make("DefaultPriority", 180, plane + 2, plane - 2, 1, false, false, false, true)
local driver = make("DrivenActive", 0, 128, 132, 1, true)
local target = PH.part({Name = "Target", Size = Vector3.one, Position = Vector3.new(10, 128, -10), Anchored = true, CanCollide = false})
local rocket = Instance.new("RocketPropulsion")
rocket.Target, rocket.TargetRadius = target, 1
rocket.MaxThrust, rocket.MaxSpeed, rocket.ThrustP, rocket.ThrustD = 4000, 30, 5, 0.001
rocket.CartoonFactor, rocket.TurnP, rocket.TurnD, rocket.MaxTorque = 0, 64, 16, Vector3.one * 16
rocket.Parent = driver.a

local function heights(c)
	local a, b = c.a, c.b
	return table.concat({if a.Parent then a.Parent.Name else "-", number(a.Position.Y),
		if b.Parent then b.Parent.Name else "-", number(b.Position.Y), number(a.AssemblyCenterOfMass.Y)}, " ")
end
local f = 0
local post = run.PostSimulation:Connect(function()
	if f == 1 or f >= 4 and f <= 12 then
		for _, c in cases do PH.note(c.name .. "-post", heights(c)) end
	end
end)
for frame = 1, 46 do PH.at(frame, function() f = frame end) end
PH.at(5, function()
	for _, c in moving do c.a.AssemblyLinearVelocity = -Vector3.yAxis * 60 end
	rocket:Fire()
end)
PH.at(44, function()
	for _, c in cases do
		for _, p in {c.a, c.b} do
			PH.note(c.name .. p.Name .. "-held", snapshot(p))
			if not p.Parent then p.Parent = storage end
		end
	end
end)
PH.at(46, function()
	for _, c in cases do
		if c == driver then
			for _, p in {c.a, c.b} do PH.note(c.name .. p.Name .. "-after", snapshot(p)) end
		end
	end
end)
PH.run()
post:Disconnect()
