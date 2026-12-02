-- physics: frames=84 context=server tags=measurement,legacy,rocket,steering studio-version=0.747
local group = Instance.new("Folder", workspace)
local oldGravity = workspace.Gravity
workspace.Gravity = 0
local origin = Vector3.new(0, 128, 0)
local cube = Vector3.one * 2
local block = Vector3.new(2, 4, 6)
local yaw = Vector3.new(100, 0, -100)
local pitch = Vector3.new(0, 100, -100)
local diagonal = Vector3.new(60, 80, -100)
local near = Vector3.new(10, 0, -10)
local high = Vector3.one * 100000
local function part(label, size, density, pose, anchored)
	local p = PH.part({
		Name = label,
		Size = size,
		CFrame = pose,
		Anchored = anchored,
		CanCollide = false,
		CanTouch = false,
		CustomPhysicalProperties = PhysicalProperties.new(density, 0, 0),
	}, group)
	if not anchored then
		p:SetNetworkOwner(nil)
		assert(p:GetNetworkOwner() == nil)
	end
	return p
end
local timebase = part("timebase", cube, 1, CFrame.new(0, 200, 0), false)
timebase.AssemblyLinearVelocity = Vector3.xAxis * 12
PH.trace(timebase, "timebase")
local tick = 0
PH.watch(game:GetService("RunService").PostSimulation, "dt", function(dt)
	tick += 1
	return string.format("%d %.9g", tick, dt)
end)
PH.note("fallenHeight", workspace.FallenPartsDestroyHeight)
local states = {}
local function state(p)
	if not p:IsDescendantOf(workspace) then return "gone" end
	local values = { p.CFrame:GetComponents() }
	for _, v in { p.AssemblyLinearVelocity, p.AssemblyAngularVelocity } do
		table.insert(values, v.X)
		table.insert(values, v.Y)
		table.insert(values, v.Z)
	end
	for i, value in values do
		values[i] = if value ~= value then "nan" else string.format("%.9g", value)
	end
	return table.concat(values, " ")
end
local function arm(label, size, density, goal, torque, turnP, cartoon, maxThrust, roll)
	local p = part(label, size, density, CFrame.new(origin) * CFrame.Angles(0, 0, roll or 0), false)
	local target = part(label .. ".goal", cube, 1, CFrame.new(origin + goal), true)
	local c = Instance.new("RocketPropulsion")
	c.Target, c.TargetRadius = target, 1
	c.MaxSpeed, c.MaxThrust, c.ThrustP, c.ThrustD = 30, maxThrust or 0.01, 5, 0.001
	c.TurnP, c.TurnD, c.CartoonFactor, c.MaxTorque = turnP, 16, cartoon, torque
	c.Parent = p
	PH.watch(c.ReachedTarget, label .. ".reached")
	PH.watch(p.Destroying, label .. ".destroying")
	PH.watch(p.AncestryChanged, label .. ".parent", function(_, parent)
		return if parent then parent.ClassName else "nil"
	end)
	PH.note(label .. ".mass", p.AssemblyMass)
	PH.note(label .. ".state", state(p))
	table.insert(states, { label = label, body = p, mover = c })
end
arm("cube", cube, 1, yaw, high, 64, 1)
arm("heavy", cube, 2, yaw, high, 64, 1)
arm("small", Vector3.one, 8, yaw, high, 64, 1)
arm("long", Vector3.new(1, 2, 4), 1, yaw, high, 64, 1)
arm("wide", Vector3.new(4, 2, 1), 1, yaw, high, 64, 1)
arm("blockYaw", block, 1, yaw, high, 64, 1)
arm("blockPitch", block, 1, pitch, high, 64, 1)
arm("blockMixed", block, 1, diagonal, high, 64, 1)
for _, cap in { 0, 0.001, 0.25, 1, 4, 16 } do
	arm("cap" .. tostring(cap), cube, 1, yaw, Vector3.one * cap, 1024, 1)
end
arm("localX", cube, 1, yaw, Vector3.xAxis * 0.25, 1024, 1)
arm("rolledX", cube, 1, yaw, Vector3.xAxis * 0.25, 1024, 1, nil, math.pi / 2)
for _, factor in { 0, 0.001, 0.1, 0.7, 1 } do
	arm("near" .. tostring(factor), cube, 1, near, Vector3.one * 16, 64, factor, 4000)
end
arm("farZero", cube, 1, yaw, Vector3.one * 16, 64, 0, 4000)
PH.at(5, function()
	for _, item in states do item.mover:Fire() end
end)
local function observe()
	for _, item in states do PH.note(item.label .. ".state", state(item.body)) end
end
for f = 2, 84 do PH.at(f, observe) end
PH.run(84)
for _, item in states do PH.note(item.label .. ".end", state(item.body)) end
group:Destroy()
workspace.Gravity = oldGravity
