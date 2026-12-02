-- physics: frames=46 context=server tags=fallen,mover studio-version=0.747
workspace.Gravity = 0
local run = game:GetService("RunService")
local marker = PH.part({ Name = "Marker", Position = Vector3.new(0, 300, 64), Anchored = true })
PH.trace(marker)
local function part(name, position, parent, fixed)
	local p = PH.part({ Name = name, Position = position, Size = Vector3.one * 2, Anchored = fixed, CanCollide = false,
		CanTouch = false, CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0) }, parent)
	if not fixed then p:SetNetworkOwner(nil) end
	return p
end
local group = Instance.new("Model")
group.Name, group.Parent = "Rig", workspace
local retained = Instance.new("StringValue")
retained.Name, retained.Parent = "Retained", group
local body = part("Moving", Vector3.new(0, 128, 0), group, false)
local target = part("Target", Vector3.new(10, 128, -10), workspace, true)
local falling = part("Crossing", Vector3.new(32, workspace.FallenPartsDestroyHeight + 1, 0), workspace, false)
local drive = Instance.new("RocketPropulsion")
drive.Target, drive.TargetRadius = target, 1
drive.MaxThrust, drive.MaxSpeed, drive.ThrustP, drive.ThrustD = 4000, 30, 5, 0.001
drive.CartoonFactor, drive.TurnP, drive.TurnD, drive.MaxTorque = 0, 64, 16, Vector3.one * 16
drive.Parent = body
local phase = "setup"
for _, item in { group, body, falling, retained } do
	PH.watch(item.AncestryChanged, item.Name .. "-ancestry", function(_, parent)
		return phase .. " " .. (if parent then parent.Name else "-")
	end)
	PH.watch(item.Destroying, item.Name .. "-destroy", function() return phase end)
end
local function finite(v) return v == v and math.abs(v) < math.huge end
local function sample(p)
	local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = p.CFrame:GetComponents()
	local rotation = finite(r00) and finite(r01) and finite(r02) and finite(r10) and finite(r11) and finite(r12) and finite(r20) and finite(r21) and finite(r22)
	local position = finite(x) and finite(y) and finite(z)
	local linear, spin = p.AssemblyLinearVelocity, p.AssemblyAngularVelocity
	return string.format("%s %s %s %s %s", if p.Parent then p.Parent.Name else "-", tostring(position), tostring(rotation), tostring(finite(linear.Magnitude)), tostring(finite(spin.Magnitude)))
end
local seen = {}
local function record(stage)
	for _, p in { body, falling } do
		local key, value = p.Name .. "-" .. stage, sample(p)
		if seen[key] ~= value then PH.note(key, value); seen[key] = value end
	end
end
local post = run.PostSimulation:Connect(function() phase = "post"; record("post") end)
local heart = run.Heartbeat:Connect(function() phase = "heartbeat"; record("heartbeat") end)
for f = 1, 46 do
	PH.at(f, function() phase = "pre"; record("pre") end)
end
PH.at(5, function() drive:Fire(); falling.AssemblyLinearVelocity = -Vector3.yAxis * 60 end)
PH.at(44, function()
	for _, p in { body, falling } do
		if not p.Parent then PH.note(p.Name .. "-reparent", pcall(function() p.Parent = game:GetService("ReplicatedStorage") end)) end
	end
end)
PH.run()
post:Disconnect()
heart:Disconnect()
