-- physics: frames=102 context=loopback tags=contact,restitution,impulse studio-version=0.747
-- The two roles build their own lanes on opposite sides of the world.
local server = game:GetService("RunService"):IsServer()
local sign = if server then 1 else -1
local lane = 0

local function vectors(linear, angular)
	return string.format("%.9g %.9g %.9g %.9g %.9g %.9g",
		linear.X, linear.Y, linear.Z, angular.X, angular.Y, angular.Z)
end

local function readMotion(part, edge)
	local point = part.CFrame:PointToWorldSpace(edge)
	return vectors(part.AssemblyLinearVelocity, part.AssemblyAngularVelocity)
		.. string.format(" %.9g", part:GetVelocityAtPosition(point).Y)
end

local function experiment(shape, support, frame, elasticity, method, writeFraction, impulseFirst)
	lane += 1
	local label = string.format("%s-%s-%d-%d-%s", shape, support, frame, elasticity * 100, method)
	local tile = shape == "tile"
	local size = if tile then Vector3.new(0.5, 4, 2) else Vector3.one * 2
	local edge = Vector3.new(if tile then size.X / 2 else 0, -size.Y / 2, 0)
	local z = sign * (16 * lane)
	local properties = PhysicalProperties.new(0.7, 0.3, elasticity, 1, 1)
	local floor
	if support ~= "free" then
		floor = PH.part({ Name = label .. "-floor", Anchored = true, Size = Vector3.new(64, 1, 12),
			Position = Vector3.new(0, -0.5, z), CustomPhysicalProperties = properties })
	end
	local part
	local function spawnBody()
		local clearance = if support == "free" then 24 elseif support == "fresh" then 0.2 else 0
		part = PH.part({ Name = label, Shape = if tile then Enum.PartType.Block else Enum.PartType.Ball,
			Size = size, Position = Vector3.new(0, size.Y / 2 + clearance, z), CustomPhysicalProperties = properties })
		if server then part:SetNetworkOwner(nil) end
		PH.trace(part, label)
	end
	if support == "resting" then
		spawnBody()
	elseif support == "free" then
		PH.at(frame - 1, spawnBody)
	else
		PH.at(frame, spawnBody)
	end

	PH.at(frame, function()
		local deltaV = if tile then part.CFrame.RightVector * 9 else Vector3.yAxis * -24
		local impulse = deltaV * part.AssemblyMass
		local point = part.Position + Vector3.yAxis * 1.7
		local deltaW = if tile then part:TorqueToAngularAcceleration((point - part.AssemblyCenterOfMass):Cross(impulse)) else Vector3.zero
		PH.note(label .. ".touching", floor ~= nil and table.find(part:GetTouchingParts(), floor) ~= nil)
		PH.note(label .. ".before", readMotion(part, edge))
		PH.note(label .. ".delta", vectors(deltaV, deltaW))
		local fraction = writeFraction or (if method == "write" then 1 else 0)
		local function queueImpulse()
			local remainder = impulse * (1 - fraction)
			if tile then part:ApplyImpulseAtPosition(remainder, point) else part:ApplyImpulse(remainder) end
		end
		if impulseFirst then queueImpulse() end
		if fraction > 0 then
			part.AssemblyLinearVelocity += deltaV * fraction
			if tile then part.AssemblyAngularVelocity += deltaW * fraction end
		end
		if fraction < 1 and not impulseFirst then queueImpulse() end
		PH.note(label .. ".immediate", readMotion(part, edge))
	end)
end

workspace.Gravity = 196.2
for _, frame in { 15, 90 } do
	PH.at(frame, function()
		PH.note("worldPhase", math.round(240 * workspace.DistributedGameTime) % 4)
	end)
	for _, shape in { "sphere", "tile" } do
		for _, elasticity in { 0, 0.5 } do
			for _, method in { "write", "impulse" } do
				experiment(shape, "resting", frame, elasticity, method)
			end
		end
	end
end

-- Airborne twins check the two ways of specifying momentum. The gap control tests a new floor contact.
for _, method in { "write", "impulse" } do
	for _, shape in { "sphere", "tile" } do
		experiment(shape, "free", 90, 0, method)
	end
	for _, elasticity in { 0, 0.5 } do
		experiment("sphere", "fresh", 90, elasticity, method)
	end
end

-- Keep total momentum fixed as the share written into the velocity properties changes.
for _, elasticity in { 0, 0.5 } do
	for _, percent in { 25, 50, 75 } do
		experiment("sphere", "resting", 90, elasticity, "write" .. percent, percent / 100)
	end
	experiment("sphere", "resting", 90, elasticity, "impulseFirst50", 0.5, true)
	experiment("tile", "resting", 90, elasticity, "write50", 0.5)
	experiment("tile", "resting", 90, elasticity, "impulseFirst50", 0.5, true)
end
for _, shape in { "sphere", "tile" } do
	experiment(shape, "free", 90, 0, "write50", 0.5)
	experiment(shape, "free", 90, 0, "impulseFirst50", 0.5, true)
end
PH.run(102)
