-- physics: frames=40 context=server tags=movers,align-orientation,twist studio-version=0.747
-- Measure spin about the goal axis while an orientation drive corrects a transverse error.
local savedGravity = workspace.Gravity
workspace.Gravity = 0
local group = Instance.new("Folder", workspace)
local cube = Vector3.one * 2
local unitDensity = PhysicalProperties.new(1, 0, 0)
local function part(label, height, size, angle)
	local p = PH.part({
		Name = label, Size = size, CFrame = CFrame.new(0, height, 0) * CFrame.Angles(0, 0, angle),
		CanCollide = false, CanTouch = false, CustomPhysicalProperties = unitDensity,
	}, group)
	p:SetNetworkOwner(nil)
	PH.trace(p, label)
	return p
end
local freeClock = part("clock", 190, cube, 0)
freeClock.AssemblyLinearVelocity = Vector3.xAxis * 12
PH.watch(game:GetService("RunService").PostSimulation, "dt", function(dt) return string.format("%.9g", dt) end)

local function arm(label, height, size, twist, cap, gain, pure)
	local p = part(label, height, size, if pure then 0 else 0.25)
	local c = Instance.new("AlignOrientation")
	c.Mode = Enum.OrientationAlignmentMode.OneAttachment
	c.AlignType = Enum.AlignType.PrimaryAxisParallel
	c.Attachment0 = Instance.new("Attachment", p)
	c.CFrame = CFrame.identity
	c.MaxTorque, c.MaxAngularVelocity, c.Responsiveness = cap, 100, gain
	c.Parent = p
	p.AssemblyAngularVelocity = if pure then Vector3.new(twist, 0, 0) else Vector3.new(twist, 1, -0.4)
	if not pure then
		PH.at(8, function() p.AssemblyAngularVelocity += Vector3.yAxis * 3 end)
		PH.at(18, function() c.Enabled = false end)
		PH.at(22, function() c.Enabled = true end)
		PH.at(30, function() c.CFrame = CFrame.Angles(0, 0.35, 0) end)
	end
end

arm("positive",     100, cube,  2,    1e5, 10, false)
arm("negative",     108, cube, -2,    1e5, 10, false)
arm("initialZero",  116, cube,  0,    1e5, 10, false)
arm("unloaded",     124, cube,  2,    1e5, 10, true)
arm("limited",      132, cube,  2,    16,  10, false)
arm("weak",         140, cube,  2,    1e5,  5, false)
arm("rectangle",    148, Vector3.new(2, 4, 6), 2, 1e5, 10, false)
arm("smallTwist",   156, cube, 0.01, 1e5, 10, false)

PH.run()
group:Destroy()
workspace.Gravity = savedGravity
