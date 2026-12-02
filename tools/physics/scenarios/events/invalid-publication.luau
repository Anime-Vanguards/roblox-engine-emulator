-- physics: frames=46 context=server tags=fallen,mover studio-version=0.747
workspace.Gravity = 0
local run = game:GetService("RunService")
local storage = game:GetService("ReplicatedStorage")
local nan = 0 / 0
local phase = "setup"
local cases, last = {}, {}
local function make(name, position, anchored)
	local part = PH.part({
		Name = name, Position = position, Size = Vector3.one * 2,
		Anchored = anchored, CanCollide = false, CanTouch = false,
		CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
	})
	if not anchored then part:SetNetworkOwner(nil) end
	return part
end

PH.trace(make("Marker", Vector3.new(0, 300, 64), true))
local function watch(name, x, anchored)
	local part = make(name, Vector3.new(x, 128, 0), anchored)
	table.insert(cases, part)
	PH.watch(part.AncestryChanged, name .. "-parent", function(_, parent)
		return phase .. " " .. (if parent then parent.Name else "-")
	end)
	PH.watch(part.Destroying, name .. "-destroy", function() return phase end)
	return part
end
local moving = watch("Driven", 0, false)
local target = make("Target", Vector3.new(10, 128, -10), true)
local rocket = Instance.new("RocketPropulsion")
rocket.Target, rocket.TargetRadius = target, 1
rocket.MaxThrust, rocket.MaxSpeed, rocket.ThrustP, rocket.ThrustD = 4000, 30, 5, 0.001
rocket.CartoonFactor, rocket.TurnP, rocket.TurnD, rocket.MaxTorque = 0, 64, 16, Vector3.one * 16
rocket.Parent = moving

local spin = watch("Spin", 40, false)
local linear = watch("Linear", 60, false)
local orientation = watch("Rotation", 80, false)
local translate = watch("PositionX", 100, false)
local fixed = watch("AnchoredX", 120, true)
local fixedRotation = watch("AnchoredRotation", 140, true)
local repaired = watch("Repaired", 160, false)

local function fields(...)
	local values = table.pack(...)
	for i = 1, values.n do
		local x = values[i]
		values[i] = if x ~= x then "N" elseif x == math.huge then "+" elseif x == -math.huge then "-" else "F"
	end
	return table.concat(values)
end
local function sample()
	for _, p in cases do
		local x, y, z, a, b, c, d, e, f, g, h, i = p.CFrame:GetComponents()
		local v, w = p.AssemblyLinearVelocity, p.AssemblyAngularVelocity
		local value = table.concat({
			if p.Parent then p.Parent.Name else "-", fields(x, y, z), fields(a, b, c, d, e, f, g, h, i),
			fields(v.X, v.Y, v.Z), fields(w.X, w.Y, w.Z),
		}, " ")
		local key = p.Name .. "-" .. phase
		if last[key] ~= value then PH.note(key, value); last[key] = value end
	end
end
local function rotateInvalid(p)
	local x, y, z = p.Position.X, p.Position.Y, p.Position.Z
	p.CFrame = CFrame.new(x, y, z, nan, nan, nan, nan, nan, nan, nan, nan, nan)
end

local post = run.PostSimulation:Connect(function() phase = "post"; sample() end)
local heartbeat = run.Heartbeat:Connect(function() phase = "heartbeat"; sample() end)
for frame = 1, 46 do
	PH.at(frame, function() phase = "pre"; sample() end)
end
PH.at(5, function()
	rocket:Fire()
	local function write(p, set)
		PH.note(p.Name .. "-write", pcall(set))
	end
	write(spin, function() spin.AssemblyAngularVelocity = Vector3.new(0, nan, 0) end)
	write(linear, function() linear.AssemblyLinearVelocity = Vector3.new(nan, 0, 0) end)
	write(orientation, function() rotateInvalid(orientation) end)
	write(translate, function() translate.CFrame = CFrame.new(nan, 128, 0) end)
	write(fixed, function() fixed.CFrame = CFrame.new(nan, 128, 0) end)
	write(fixedRotation, function() rotateInvalid(fixedRotation) end)
	write(repaired, function()
		local original = repaired.CFrame
		rotateInvalid(repaired)
		repaired.CFrame = original
	end)
	phase = "write"; sample(); phase = "pre"
end)
PH.at(44, function()
	for _, p in cases do
		if not p.Parent then PH.note(p.Name .. "-reparent", pcall(function() p.Parent = storage end)) end
	end
end)
PH.run()
post:Disconnect()
heartbeat:Disconnect()
