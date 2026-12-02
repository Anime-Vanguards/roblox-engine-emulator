-- physics: frames=4 context=client tags=fallen,mover studio-version=0.747
workspace.Gravity = 0
local run = game:GetService("RunService")
local storage = game:GetService("ReplicatedStorage")
local phase = "setup"
local bodies = {}

local function fields(...)
	local values = { ... }
	for i, value in values do
		values[i] = if value ~= value then "N" elseif math.abs(value) == math.huge then "I" else "F"
	end
	return table.concat(values)
end

local function read(part)
	local x, y, z, a, b, c, d, e, f, g, h, i = part.CFrame:GetComponents()
	local v, w = part.AssemblyLinearVelocity, part.AssemblyAngularVelocity
	return table.concat({
		if part.Parent then part.Parent.Name else "-",
		fields(x, y, z), fields(a, b, c, d, e, f, g, h, i),
		fields(v.X, v.Y, v.Z), fields(w.X, w.Y, w.Z),
	}, " ")
end

local function pair(name, x, spacing, collidable)
	local body = PH.part({ Name = name, Position = Vector3.new(x, 0, 0), Size = Vector3.one, CanCollide = collidable })
	local target = PH.part({ Name = name .. "Target", Position = Vector3.new(x + spacing, 0, 0), Size = Vector3.one })
	table.insert(bodies, body)
	PH.trace(target)
	PH.watch(body.AncestryChanged, name .. "-parent", function(_, parent)
		return phase .. " " .. (if parent then parent.Name else "-") .. " " .. read(body)
	end)
	PH.watch(body.Destroying, name .. "-destroy", function() return phase end)
	local rocket = Instance.new("RocketPropulsion")
	rocket.Target = target
	rocket.Parent = body
	rocket:Fire()
	PH.note(name .. "-fired", read(body))
end

pair("Solid", 0, 0, true)
pair("Pass", 64, 0, false)
pair("Finite", 128, 8, true)

local function sample(label)
	for _, body in bodies do PH.note(body.Name .. "-" .. label, read(body)) end
end

local post = run.PostSimulation:Connect(function() phase = "post"; sample(phase) end)
local heartbeat = run.Heartbeat:Connect(function() phase = "heartbeat"; sample(phase) end)
for n = 1, 4 do
	PH.at(n, function()
		phase = "pre"
		sample(phase)
		if n == 3 then
			for _, body in bodies do
				if not body.Parent then
					body.Parent = storage
					PH.note(body.Name .. "-restored", read(body))
				end
			end
		end
	end)
end
PH.run()
post:Disconnect()
heartbeat:Disconnect()
