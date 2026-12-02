-- physics: frames=10 context=client tags=flight,gravity,impulse,weld studio-version=0.747
-- Reproduce the thrown-part test, including the write to the second member of its weld.
local rs = game:GetService("RunService")
local launch = Vector3.new(30, 60, -20)

local function part(x, rotation, disableTouchAndQuery)
	local p = Instance.new("Part")
	p.Size = Vector3.new(2, 2, 2)
	p.Anchored = false
	p.CanCollide = false
	if disableTouchAndQuery then
		p.CanQuery = false
		p.CanTouch = false
	end
	local origin = CFrame.new(x, 500, 0)
	p.CFrame = if rotation then origin * rotation else origin
	p.Parent = workspace
	return p
end

local thrown, legacy, pushed, dropped = part(0), part(10), part(20), part(30)
thrown.AssemblyLinearVelocity = launch
legacy.Velocity = launch
pushed:ApplyImpulse(launch * pushed:GetMass())
PH.note("impulseInitiallyZero", pushed.AssemblyLinearVelocity == Vector3.zero)

local a, b = part(40), part(43)
local weld = Instance.new("WeldConstraint")
weld.Part0, weld.Part1 = a, b
weld.Parent = a
b.AssemblyLinearVelocity = launch
PH.note("partnerReadsLaunch", a.AssemblyLinearVelocity == launch and a.Velocity == launch)

local rotation = CFrame.Angles(0.2, 0.4, 0.1)
local rotated = part(50, rotation)
local flyprobe = part(60, rotation, true)
rotated.AssemblyLinearVelocity = launch
flyprobe.AssemblyLinearVelocity = launch
local lanes = {
	{ "Thrown", thrown }, { "Legacy", legacy }, { "Pushed", pushed }, { "Dropped", dropped },
	{ "WeldA", a }, { "WeldB", b }, { "Rotated", rotated }, { "FlyprobeFlags", flyprobe },
}
PH.note("creationResidue", math.round(workspace.DistributedGameTime * 240) % 4)
PH.note("gravity", workspace.Gravity)
PH.note("cubeMass", pushed:GetMass())
PH.note("weldMass", a.AssemblyMass)
for _, lane in lanes do
	PH.trace(lane[2], lane[1])
end

-- The original assertion reads Heartbeat number ten. Retain that observation alongside PostSimulation.
local beats = 0
local connection = rs.Heartbeat:Connect(function()
	beats += 1
	if beats == 10 then
		PH.note("heartbeat10Frame", PH.frame())
		for _, lane in lanes do
			local p = lane[2].Position
			local v = lane[2].AssemblyLinearVelocity
			PH.note("heartbeat10" .. lane[1], string.format("%.9g %.9g %.9g %.9g %.9g %.9g", p.X, p.Y, p.Z, v.X, v.Y, v.Z))
		end
	end
end)
PH.run(10)
while beats < 10 do
	rs.Heartbeat:Wait()
end
connection:Disconnect()
